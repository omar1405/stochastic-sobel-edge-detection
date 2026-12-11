#!/usr/bin/env python3
"""Design-space exploration: where does SC beat binary at a given error and fault rate?

    python scripts/dse.py

Inputs
  ppa/results/ppa_vivado_fpga.csv    Vivado runs of ppa/configs_fpga.txt (CMC VCAD;
                                     xczu7ev, row memories in block RAM, activity model
                                     of one pixel every K clocks)
  ppa/runs/<config>/vivado/*_hier.rpt  per-block LUTs and power (local only; when
                                     absent, results/dse_points.csv is reused)
  results/faults.csv                 edge error under bit flips
Outputs
  results/dse_points.csv     cost of every synthesized design point
  results/dse_win.csv        cheapest feasible SC and binary design per (eps, f)
  docs/img/dse_win.png       win map: LUTs and energy per pixel, with and without
                             a pixel-rate floor
  docs/img/dse_ceiling.png   closed-form fault ceilings and minimum T / n

The equations are in docs/fault_tolerance.md. Costs: LUTs (block RAM is reported
separately), and dynamic energy per pixel = P_dyn x K x clock period. Device
static power is left out: it belongs to the whole FPGA, not to the design.
Binary + TMR triplicates everything except the line buffers (assumed fault-free,
as in the fault model) and adds one majority LUT per output bit and stage.
"""
from __future__ import annotations

import csv
import math
import pathlib

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]

RATE_FLOORS = (0.0, 50.0)  # Mpx/s pixel-rate floors (Vivado Fmax / K)
EPS = [0.001, 0.005, 0.01, 0.02, 0.05, 0.1, 0.2]
DEBIAS_LUT = 3 * 24        # per stage: 8-bit subtract and constant multiply at counter rate (estimate)
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"


# ----------------------------------------------------------------------------- cost table
def _rows(path):
    if not path.exists():
        return []
    with open(path, newline="") as fh:
        return list(csv.DictReader(fh))


def _hier(name, rpt, col):
    """Sum of column `col` over instances named u_lb in a Vivado hierarchical report."""
    p = ROOT / "ppa" / "runs" / name / "vivado" / rpt
    if not p.exists():
        return None
    head, tot, found = None, 0.0, False
    for line in p.read_text(errors="ignore").splitlines():
        if not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip("|").split("|")]
        if any(c == col or c.startswith(col + " ") for c in cells):
            head = cells
            k = next(i for i, c in enumerate(cells) if c.startswith(col))
            continue
        if head and len(cells) == len(head) and cells[0].split("/")[-1].strip() == "u_lb":
            try:
                tot += float(cells[k])
                found = True
            except ValueError:
                pass
    return tot if found else None


def collect():
    cfg = {}
    for line in (ROOT / "ppa" / "configs_fpga.txt").read_text().splitlines():
        t = line.split()
        if t and not t[0].startswith("#"):
            cfg[t[0]] = (float(t[2]), dict(kv.split("=", 1) for kv in t[4].split(",")))
    viv = {r["config"]: r for r in _rows(ROOT / "ppa" / "results" / "ppa_vivado_fpga.csv")}
    old = {r["config"]: r for r in _rows(ROOT / "results" / "dse_points.csv")}
    rng_name = {0: "LFSR", 1: "van der Corput", 2: "LFSR, stride 8", 3: "deterministic"}
    out = []
    for name, d in viv.items():
        if name not in cfg:
            continue
        clk, prm = cfg[name]
        if "T" in prm:
            T, P = int(prm["T"]), int(prm["P"])
            kind, size, K, var = "SC", T, T // P, rng_name[int(prm.get("RNG", 0))]
        else:
            kind, size, K, var, P = "binary", int(prm["DW"]), 1, "none", 1
        lut, bram = float(d["lut"]), float(d["bram"])
        fmax, pdyn = float(d["fmax_mhz"]), float(d["dyn_power_w"])
        lb_lut = _hier(name, "util_hier.rpt", "Total LUTs")
        lb_w = _hier(name, "power_hier.rpt", "Power")
        if lb_lut is None or lb_w is None:
            if name not in old:
                continue
            lb_lut, lb_w = float(old[name]["lb_lut"]), float(old[name]["lb_power_w"])
        out.append(dict(config=name, kind=kind, variant=var, size=size, P=P, K=K,
                        lut=lut, ff=float(d["ff"]), bram=bram, lb_lut=lb_lut,
                        dyn_power_w=pdyn, lb_power_w=lb_w, clock_ns=clk, fmax=fmax,
                        rate=fmax / K, energy_pj=pdyn * K * clk * 1000))
    out.sort(key=lambda r: (r["kind"], r["variant"], r["size"], r["P"]))
    with open(ROOT / "results" / "dse_points.csv", "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(out[0]), lineterminator="\n")
        w.writeheader()
        for r in out:
            w.writerow({k: (f"{v:.5g}" if isinstance(v, float) else v) for k, v in r.items()})
    return out


def costs(p, tmr=False):
    """(LUTs, dynamic energy pJ/pixel) of a design point."""
    lut, e = p["lut"], p["energy_pj"]
    if tmr:
        e_lb = p["lb_power_w"] * p["K"] * p["clock_ns"] * 1000
        lut = p["lb_lut"] + 3 * (lut - p["lb_lut"]) + 3 * p["size"]
        e = e_lb + 3 * (e - e_lb)
    return lut, e


# ----------------------------------------------------------------------------- accuracy
def accuracy_table():
    acc = {}
    for r in _rows(ROOT / "results" / "faults.csv"):
        acc[(r["design"], r["variant"], int(r["size"]), float(r["f"]))] = 1 - float(r["f1"])
    return acc


def candidates(points, acc, f, eps, floor, objective):
    """Cheapest feasible SC and binary design (dicts) at fault rate f and error bound eps."""
    best = {"SC": None, "binary": None}
    for p in points:
        if p["rate"] < floor:
            continue
        if p["kind"] == "SC":
            opts = [(p["variant"], False)]
            if p["variant"] == "deterministic":
                opts.append((p["variant"] + ", debiased", False))
        else:
            opts = [("none", False), ("TMR", True)]
        for var, t in opts:
            key = (p["kind"], var, p["size"], f)
            if key not in acc or acc[key] > eps:
                continue
            a, e = costs(p, t)
            if var.endswith("debiased"):
                a += DEBIAS_LUT
            c = a if objective == "LUTs" else e
            if best[p["kind"]] is None or c < best[p["kind"]]["cost"]:
                best[p["kind"]] = dict(cost=c, area=a, energy=e, err=acc[key],
                                       name=p["config"] + ("+TMR" if t else "")
                                       + ("+debias" if var.endswith("debiased") else ""))
    return best["SC"], best["binary"]


def win_table(points, acc):
    fs = sorted({k[3] for k in acc})
    rows = []
    for floor in RATE_FLOORS:
        for obj in ("LUTs", "energy"):
            for f in fs:
                for eps in EPS:
                    sc, be = candidates(points, acc, f, eps, floor, obj)
                    rows.append(dict(rate_floor=floor, objective=obj, f=f, eps=eps,
                                     sc=sc["name"] if sc else "", sc_cost=sc["cost"] if sc else "",
                                     binary=be["name"] if be else "",
                                     binary_cost=be["cost"] if be else "",
                                     ratio=(sc["cost"] / be["cost"]) if sc and be else ""))
    with open(ROOT / "results" / "dse_win.csv", "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        for r in rows:
            w.writerow({k: (f"{v:.4g}" if isinstance(v, float) else v) for k, v in r.items()})
    return rows, fs


# ----------------------------------------------------------------------------- plots
def plot_win(rows, fs, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.colors import ListedColormap
    fig, axs = plt.subplots(2, 2, figsize=(11, 7.4))
    cmap = ListedColormap(["#e6e6e6", "#257de0", "#f47230"])     # none, SC wins, binary wins
    for j, floor in enumerate(RATE_FLOORS):
        for i, obj in enumerate(("LUTs", "energy")):
            ax = axs[i][j]
            grid = np.zeros((len(EPS), len(fs)))
            for r in rows:
                if r["rate_floor"] != floor or r["objective"] != obj:
                    continue
                y, x = EPS.index(r["eps"]), fs.index(r["f"])
                if r["sc"] and (not r["binary"] or r["ratio"] < 1):
                    grid[y, x] = 1
                elif r["binary"]:
                    grid[y, x] = 2
                txt = ""
                if r["sc"] and r["binary"]:
                    txt = f"{r['ratio']:.2f}"
                elif r["sc"]:
                    txt = "SC"
                elif r["binary"]:
                    txt = "bin"
                ax.text(x, y, txt, ha="center", va="center", fontsize=7,
                        color="white" if grid[y, x] in (1, 2) else INK2)
            ax.imshow(grid, cmap=cmap, vmin=0, vmax=2, aspect="auto", origin="lower")
            ax.set_xticks(range(len(fs)))
            ax.set_xticklabels(["0" if f == 0 else f"{f:g}" for f in fs], fontsize=7, rotation=45)
            ax.set_yticks(range(len(EPS)))
            ax.set_yticklabels([f"{100 * e:g}%" for e in EPS], fontsize=7)
            ax.set_title(f"{'LUTs' if obj == 'LUTs' else 'energy per pixel'}, pixel rate >= "
                         f"{floor:g} Mpx/s", loc="left", fontsize=10, color=INK)
            if i == 1:
                ax.set_xlabel("bit-flip probability f", color=INK2)
            if j == 0:
                ax.set_ylabel("edge error bound eps (1 - F1)", color=INK2)
            for s in ax.spines.values():
                s.set_visible(False)
    fig.suptitle("Cheapest feasible SC design / cheapest feasible binary design "
                 "on a Zynq UltraScale+ (blue: SC cheaper; orange: binary cheaper; "
                 "grey: neither meets eps)", x=0.01, ha="left", fontsize=9, color=INK)
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def t_min(eps, f):
    """Smallest power-of-two T with 1/(3T^2) + f/T + f^2/3 <= eps^2 (value RMSE), or None."""
    disc = 5 * f * f / 9 + 4 * eps * eps / 3
    u = 1.5 * (-f + math.sqrt(disc))
    if u <= 0:
        return None
    return 2 ** max(1, math.ceil(math.log2(1 / u)))


def n_min(eps, f):
    """Smallest n with 1/(3*4^n) + f/3 <= eps^2, or None."""
    m = 3 * eps * eps - f
    if m <= 0:
        return None
    return max(1, math.ceil(0.5 * math.log2(1 / m)))


def plot_ceiling(out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    eps = np.logspace(-4, -0.5, 200)
    fig, axs = plt.subplots(1, 2, figsize=(10.5, 3.9))
    ax = axs[0]
    ax.plot(eps * 100, np.sqrt(3) * eps, color="#257de0", lw=2, label="SC:  f < sqrt(3) eps")
    ax.plot(eps * 100, eps, color="#00b894", lw=2, label="binary + TMR:  f < eps (about)")
    ax.plot(eps * 100, 3 * eps ** 2, color="#f47230", lw=2, label="binary:  f < 3 eps^2")
    ax.set_xscale("log"); ax.set_yscale("log")
    ax.set_xlabel("RMS error bound eps (% of full scale)", color=INK2)
    ax.set_ylabel("largest tolerable bit-flip rate", color=INK2)
    ax.set_title("Fault ceiling: no T or n meets eps above it", loc="left", fontsize=10, color=INK)
    ax.legend(fontsize=8, frameon=False)
    ax = axs[1]
    fs = np.logspace(-6, -1, 200)
    cols = ["#257de0", "#f47230", "#00b894"]
    for c, e in zip(cols, (0.002, 0.01, 0.05)):
        ts = [t_min(e, f) for f in fs]
        ns = [n_min(e, f) for f in fs]
        ax.plot(fs, [math.log2(t) if t else np.nan for t in ts], color=c, lw=2,
                label=f"SC log2 T*, eps = {100 * e:g}%")
        ax.plot(fs, [n if n else np.nan for n in ns], color=c, lw=1.5, ls="--",
                label=f"binary n*, eps = {100 * e:g}%")
    ax.set_xscale("log")
    ax.set_xlabel("bit-flip probability f", color=INK2)
    ax.set_ylabel("bits: log2 T* (SC) or n* (binary)", color=INK2)
    ax.set_title("Minimum precision that meets eps", loc="left", fontsize=10, color=INK)
    ax.legend(fontsize=7, frameon=False, ncol=1)
    for ax in axs:
        ax.grid(True, color=GRID, lw=0.8)
        ax.tick_params(colors=INK2, labelsize=8)
        for s in ("top", "right"):
            ax.spines[s].set_visible(False)
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def main():
    pts = collect()
    acc = accuracy_table()
    rows, fs = win_table(pts, acc)
    plot_win(rows, fs, ROOT / "docs" / "img" / "dse_win.png")
    plot_ceiling(ROOT / "docs" / "img" / "dse_ceiling.png")
    n_sc = sum(1 for r in rows if r["sc"] and (not r["binary"] or r["ratio"] < 1))
    print(f"{len(pts)} design points; SC cheaper in {n_sc} of {len(rows)} (rate floor, objective, f, eps) cells")


if __name__ == "__main__":
    main()
