#!/usr/bin/env python3
"""Thesis-specific PPA summary: pixel rate, energy per pixel and area breakdown.

    python scripts/ppa_sc.py

Reads ppa/configs.txt, ppa/results/ppa_{vivado,quartus,dc}.csv, results/accuracy.csv
and, when present, ppa/runs/<config>/dc/area.rpt (hierarchical area, kept off
GitHub). Writes
  results/ppa_sc.csv              one row per configuration
  docs/img/ppa_energy.png         energy per pixel against edge F1
  docs/img/ppa_area.png           ASAP7 area split into line buffers, RNGs, datapath
  README.md                       the table between <!-- PPA-SC:BEGIN/END -->

Definitions. K = T/P clocks per pixel (1 for the binary design).
  pixel rate = Fmax / K.
  energy per pixel (ASAP7) = K * (P_dyn / f_clk + P_leak / Fmax): DC reports
  dynamic power at the constraint clock f_clk, so P_dyn / f_clk is the dynamic
  energy of one clock cycle; leakage is charged for the time a pixel takes at
  Fmax. Power uses default switching activity.
If no area.rpt is available, the breakdown columns stay empty.
"""
from __future__ import annotations

import csv
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[1]
RES = ROOT / "ppa" / "results"
RNG_NAMES = {0: "LFSR", 1: "van der Corput", 2: "LFSR, stride 8", 3: "deterministic"}
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
C_RNG = {"binary": "#191919", "LFSR": "#257de0", "LFSR, stride 8": "#f47230",
         "van der Corput": "#00b894", "deterministic": "#f2a600"}
M_RNG = {"binary": "*", "LFSR": "o", "LFSR, stride 8": "s", "van der Corput": "D",
         "deterministic": "^"}
BEGIN, END = "<!-- PPA-SC:BEGIN -->", "<!-- PPA-SC:END -->"


def load(tool):
    p = RES / f"ppa_{tool}.csv"
    if not p.exists():
        return {}
    with open(p, newline="") as f:
        return {r["config"]: r for r in csv.DictReader(f)}


def fnum(x):
    try:
        v = float(x)
    except (TypeError, ValueError):
        return None
    return v


def configs():
    out = []
    for line in (ROOT / "ppa" / "configs.txt").read_text().splitlines():
        parts = line.split()
        if not parts or parts[0].startswith("#"):
            continue
        params = dict(kv.split("=", 1) for kv in parts[4].split(",")) if len(parts) > 4 else {}
        out.append((parts[0], parts[1], float(parts[3]), params))
    return out


def breakdown(name):
    """(total, line buffers, RNGs) area in um^2 from the DC hierarchy, or None."""
    p = ROOT / "ppa" / "runs" / name / "dc" / "area.rpt"
    if not p.exists():
        return None
    text = p.read_text(errors="ignore")
    if "Hierarchical area distribution" not in text:
        return None
    body = text.split("Hierarchical area distribution", 1)[1]
    rows, pending = [], None
    for line in body.splitlines():
        tok = line.split()
        if not tok or tok[0].startswith("-") or tok[0] in ("Hierarchical", "Global", "Total", "Absolute"):
            continue
        if len(tok) == 1 and not re.match(r"^[\d.]+$", tok[0]):
            pending = tok[0]                       # long name wrapped to its own line
            continue
        if pending is not None:
            tok = [pending] + tok
            pending = None
        if len(tok) >= 3 and re.match(r"^[\d.]+$", tok[1]):
            rows.append((tok[0], float(tok[1])))
    if not rows:
        return None
    total = rows[0][1]
    lb = sum(a for n, a in rows if n.split("/")[-1].endswith("u_lb"))
    rng = sum(a for n, a in rows if re.search(r"u_[ds]rng$", n.split("/")[-1]))
    return total, lb, rng


def f1_lookup():
    out = {}
    p = ROOT / "results" / "accuracy.csv"
    if p.exists():
        with open(p, newline="") as f:
            for r in csv.DictReader(f):
                out[(r["rng"], int(r["T"]))] = fnum(r["f1_vs_binary"])
    return out


def rows():
    viv, qua, dc = load("vivado"), load("quartus"), load("dc")
    f1 = f1_lookup()
    out = []
    for name, top, aclk, prm in configs():
        if top == "filter_pipeline":
            T = P = K = 1
            rng = "binary"
            label = "Binary"
            q = 1.0
        else:
            T, P = int(prm["T"]), int(prm["P"])
            K = T // P
            rng = RNG_NAMES[int(prm.get("RNG", 0))]
            label = f"SC {T}/{P}" + ("" if rng == "LFSR" else f" {rng}")
            q = f1.get((rng, T))
        v, qa, d = viv.get(name, {}), qua.get(name, {}), dc.get(name, {})
        vf = fnum(v.get("fmax_mhz"))
        qf = fnum(qa.get("restricted_fmax_mhz") or qa.get("fmax_mhz"))
        af = fnum(d.get("fmax_mhz"))
        pdyn, pleak = fnum(d.get("dyn_power_uw")), fnum(d.get("leak_power_uw"))
        fclk = 1000.0 / aclk                                   # MHz
        epx = K * (pdyn / fclk + pleak / af) if pdyn is not None and pleak is not None and af else None
        bd = breakdown(name)
        r = dict(config=name, label=label, rng=rng, T=T, P=P, K=K,
                 edge_f1=q,
                 viv_lut=fnum(v.get("lut")), viv_ff=fnum(v.get("ff")), viv_fmax=vf,
                 viv_mpx=vf / K if vf else None,
                 qua_alm=fnum(qa.get("alm")), qua_fmax=qf, qua_mpx=qf / K if qf else None,
                 asic_area_um2=fnum(d.get("area_um2")), asic_fmax=af,
                 asic_mpx=af / K if af else None, asic_pj_px=epx,
                 lb_area=bd[1] if bd else None, rng_area=bd[2] if bd else None,
                 dp_area=(bd[0] - bd[1] - bd[2]) if bd else None,
                 lb_share_pct=100 * bd[1] / bd[0] if bd else None)
        out.append(r)
    return out


def fmt(v, nd=1):
    if v is None:
        return ""
    return f"{v:.{nd}f}"


def write_csv(data):
    p = ROOT / "results" / "ppa_sc.csv"
    nd = {"edge_f1": 3, "asic_pj_px": 3}
    with open(p, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(data[0]), lineterminator="\n")
        w.writeheader()
        for r in data:
            w.writerow({k: (fmt(v, nd.get(k, 1)) if isinstance(v, float) else v) for k, v in r.items()})


def md(v, nd=0):
    return "n/a" if v is None else f"{v:,.{nd}f}"


def readme_block(data):
    lines = ["| Design (T/P) | Edge F1 | Vivado LUT | Vivado Mpx/s | Agilex 3 ALM | Agilex 3 Mpx/s "
             "| ASAP7 area (µm²) | line buffers | ASAP7 Mpx/s | ASAP7 pJ/pixel |",
             "|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|"]
    for r in data:
        lines.append(f"| {r['label']} | {md(r['edge_f1'], 2)} | {md(r['viv_lut'])} | {md(r['viv_mpx'], 1)} "
                     f"| {md(r['qua_alm'])} | {md(r['qua_mpx'], 1)} | {md(r['asic_area_um2'])} "
                     f"| {md(r['lb_share_pct'])}{'%' if r['lb_share_pct'] is not None else ''} "
                     f"| {md(r['asic_mpx'], 1)} | {md(r['asic_pj_px'], 2)} |")
    lines += ["",
              "Every design processes 256 x 256 frames with replicate padding. Mpx/s is Fmax / K, "
              "where K = T/P clocks per pixel (1 for the binary design). Vivado: xczu7ev, placed "
              "and routed. Agilex 3: Quartus Pro, fitted. ASAP7: Design Compiler synthesis only, "
              "RVT TT; energy per pixel = K x (dynamic power / clock + leakage / Fmax), with default "
              "switching activity, so compare designs with each other rather than with other papers. "
              "\"line buffers\" is their share of the ASAP7 area; they are the same in every design.",
              "",
              "![Energy per pixel against edge quality](docs/img/ppa_energy.png)",
              "",
              "![ASAP7 area by block](docs/img/ppa_area.png)"]
    return "\n".join(lines)


def plot_energy(data, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    pts = [r for r in data if r["asic_pj_px"] is not None and r["edge_f1"] is not None]
    if not pts:
        return False
    fig, ax = plt.subplots(figsize=(7, 4.4))
    seen = set()
    for r in pts:
        g = r["rng"]
        ax.scatter(r["asic_pj_px"], r["edge_f1"], s=90 if g == "binary" else 55, color=C_RNG[g],
                   marker=M_RNG[g], edgecolor="white", linewidth=1.2, zorder=3,
                   label=None if g in seen else ("binary design" if g == "binary" else g))
        seen.add(g)
        if g in ("van der Corput", "deterministic"):
            continue                       # labelled together below
        ax.annotate(r["label"].replace("SC ", "").split(" ")[0] if g != "binary" else "binary",
                    (r["asic_pj_px"], r["edge_f1"]), textcoords="offset points", xytext=(6, -3),
                    fontsize=7, color=INK2)
    grp = [r for r in pts if r["rng"] in ("van der Corput", "deterministic")]
    if grp:
        x = min(r["asic_pj_px"] for r in grp)
        y = min(r["edge_f1"] for r in grp)
        ax.annotate("van der Corput and deterministic,\n64/8 and 256/32 (K = 8)", (x, y),
                    textcoords="offset points", xytext=(-10, -40), ha="right", fontsize=7,
                    color=INK2, arrowprops=dict(arrowstyle="-", color=INK2, lw=0.6))
    ax.set_xscale("log")
    ax.set_xlabel("ASAP7 energy per pixel (pJ, log scale)", color=INK2)
    ax.set_ylabel("edge F1 against the binary design", color=INK2)
    ax.set_title("Energy per pixel against edge quality", loc="left", fontsize=11, color=INK)
    ax.set_ylim(0, 1.05)
    ax.grid(True, color=GRID, lw=0.8)
    ax.tick_params(colors=INK2, labelsize=9)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.legend(fontsize=8, frameon=False, loc="lower right")
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    plt.close(fig)
    return True


def plot_area(data, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    pts = [r for r in data if r["lb_area"] is not None]
    if not pts:
        return False
    fig, ax = plt.subplots(figsize=(7.5, 0.38 * len(pts) + 1.4))
    y = list(range(len(pts)))[::-1]
    parts = (("lb_area", "line buffers", "#257de0"), ("rng_area", "random sources", "#f47230"),
             ("dp_area", "SC lanes, counters, control", "#00b894"))
    left = [0.0] * len(pts)
    for key, name, col in parts:
        vals = [r[key] for r in pts]
        ax.barh(y, vals, left=left, color=col, height=0.7, label=name, edgecolor="white", linewidth=1)
        left = [a + b for a, b in zip(left, vals)]
    ax.set_yticks(y)
    ax.set_yticklabels([r["label"] for r in pts], fontsize=8, color=INK)
    ax.set_xlabel("ASAP7 cell area (µm²)", color=INK2)
    ax.set_title("Where the area goes", loc="left", fontsize=11, color=INK)
    ax.grid(axis="x", color=GRID, lw=0.8)
    ax.set_axisbelow(True)
    for s in ("top", "right", "left"):
        ax.spines[s].set_visible(False)
    ax.tick_params(colors=INK2, labelsize=8, length=0)
    ax.legend(fontsize=8, frameon=False, loc="lower right")
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    plt.close(fig)
    return True


def main():
    data = rows()
    write_csv(data)
    img = ROOT / "docs" / "img"
    e = plot_energy(data, img / "ppa_energy.png")
    a = plot_area(data, img / "ppa_area.png")
    readme = ROOT / "README.md"
    text = readme.read_text(encoding="utf-8")
    if BEGIN in text and END in text and any(r["asic_area_um2"] for r in data):
        head, rest = text.split(BEGIN, 1)
        tail = rest.split(END, 1)[1]
        readme.write_text(f"{head}{BEGIN}\n{readme_block(data)}\n{END}{tail}", encoding="utf-8",
                          newline="\n")
    print(f"results/ppa_sc.csv: {len(data)} rows; energy plot {e}, area plot {a}")


if __name__ == "__main__":
    main()
