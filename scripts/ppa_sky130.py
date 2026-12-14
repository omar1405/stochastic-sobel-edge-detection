#!/usr/bin/env python3
"""SKY130 results: energy per pixel, area split and edge quality.

    python scripts/ppa_sky130.py

Reads ppa/configs_asic*.txt, ppa/results/ppa_sky130.csv and ppa_sky130_blocks.csv
(written by ppa/asic/run_asic.sh). Writes
  docs/img/ppa_sky130.png         energy per pixel and cell area of each design
  README.md                       the table between <!-- SKY130:BEGIN/END -->

Definitions. K = T/P clocks per pixel (1 for the binary design).
  energy per pixel = power * K / clock, with the power of the routed netlist
  while it processes 16 rows of the noisy test card.
  line buffers = the u_lb instances of the three stages, the rest is datapath.
  edge F1 = binary edge map against that of the 8-bit binary design, whole card.
"""
import csv
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "scripts"), str(ROOT / "model")]
from accuracy import M, S, TH_BINARY, TH_SC, f1  # noqa: E402
from test_image import test_card  # noqa: E402

RNG = {0: "LFSR", 1: "van der Corput", 2: "LFSR, stride 8", 3: "deterministic"}
BEGIN, END = "<!-- SKY130:BEGIN -->", "<!-- SKY130:END -->"
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"


def read_csv(name):
    with open(ROOT / "ppa" / "results" / name, newline="") as handle:
        return list(csv.DictReader(handle))


def configs():
    for memory, name in (("flip-flops", "configs_asic.txt"), ("SRAM", "configs_asic_sram.txt")):
        for line in (ROOT / "ppa" / name).read_text().splitlines():
            fields = line.split("#")[0].split()
            if fields:
                yield fields[0], memory, {k: int(v) for k, v in (p.split("=") for p in fields[3].split(","))}


def edge_f1(params, cache={}):
    image = test_card(256, noise=True)
    key = (params.get("T"), params.get("RNG"), params.get("DW"))
    if key not in cache:
        reference = M.sobel(M.gaussian(M.median(image)), threshold=TH_BINARY)
        if "T" in params:
            edges = S.sc_pipeline(image, params["T"], params["RNG"], thresh=TH_SC)
        else:
            drop = 8 - params["DW"]
            edges = M.sobel(M.gaussian(M.median(image >> drop), dw=params["DW"]), dw=params["DW"], threshold=TH_BINARY >> drop)
        cache[key] = f1(edges, reference)
    return cache[key]


def rows():
    total = {r["config"]: r for r in read_csv("ppa_sky130.csv")}
    buffers = {}
    for r in read_csv("ppa_sky130_blocks.csv"):
        if r["block"].split("/")[-1] == "u_lb":
            area, power = buffers.get(r["config"], (0.0, 0.0))
            buffers[r["config"]] = (area + float(r["cell_area_um2"]), power + float(r["power_mw"]))
    out = []
    for name, memory, params in configs():
        if name not in total:
            continue
        r = total[name]
        clocks = params["T"] // params["P"] if "T" in params else 1
        per_pixel = clocks * float(r["clock_ns"])           # pJ per mW
        area, power = float(r["cell_area_um2"]), float(r["power_mw"])
        lb_area, lb_power = buffers[name]
        label = (f"SC {params['T']}/{params['P']} {RNG[params['RNG']]}" if "T" in params
                 else f"Binary, {params['DW']} bits")
        out.append(dict(name=name, label=label, memory=memory, clocks=clocks, f1=edge_f1(params),
                        slack=float(r["setup_slack_ns"]), rate=1000 / per_pixel, area=area, lb_area=lb_area,
                        power=power, energy=power * per_pixel, lb_energy=lb_power * per_pixel))
    return out


def table(data):
    lines = ["| Design (T/P) | Line buffers | Edge F1 | Mpx/s | Slack (ns) | Cell area (µm²) | Datapath area (µm²) "
             "| Power (mW) | Energy (pJ/pixel) | Datapath energy (pJ/pixel) |",
             "|---|---|--:|--:|--:|--:|--:|--:|--:|--:|"]
    for r in data:
        lines.append(f"| {r['label']} | {r['memory']} | {r['f1']:.2f} | {r['rate']:,.1f} | {r['slack']:.2f} "
                     f"| {r['area']:,.0f} | {r['area'] - r['lb_area']:,.0f} | {r['power']:.1f} | {r['energy']:,.0f} "
                     f"| {r['energy'] - r['lb_energy']:,.0f} |")
    return "\n".join(lines)


def plot(data, path):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    y = list(range(len(data)))[::-1]
    fig, axes = plt.subplots(1, 2, figsize=(11, 0.46 * len(data) + 1.5), sharey=True)
    for ax, key, scale, title in ((axes[0], "energy", 1.0, "Energy per pixel (pJ)"),
                                  (axes[1], "area", 1e-6, "Cell area (mm²)")):
        low = [r["lb_" + key] * scale for r in data]
        high = [(r[key] - r["lb_" + key]) * scale for r in data]
        ax.barh(y, low, height=0.62, color="#257de0", edgecolor="white", label="line buffers")
        ax.barh(y, high, left=low, height=0.62, color="#f47230", edgecolor="white", label="datapath and the rest")
        top = max(a + b for a, b in zip(low, high))
        for yy, a, b in zip(y, low, high):
            ax.text(a + b + 0.012 * top, yy, f"{a + b:,.0f}" if key == "energy" else f"{a + b:.2f}",
                    va="center", fontsize=8, color=INK2)
        ax.set_xlim(0, top * 1.13)
        ax.set_title(title, loc="left", fontsize=11, color=INK)
        ax.grid(axis="x", color=GRID, lw=0.8)
        ax.set_axisbelow(True)
        for side in ("top", "right", "left"):
            ax.spines[side].set_visible(False)
        ax.tick_params(colors=INK2, labelsize=9, length=0)
    axes[0].set_yticks(y)
    axes[0].set_yticklabels([f"{r['label']}, {r['memory']}" for r in data], color=INK)
    axes[0].legend(fontsize=8, frameon=False, loc="upper right")
    fig.tight_layout()
    fig.savefig(path, dpi=150)
    plt.close(fig)


def main():
    data = rows()
    plot(data, ROOT / "docs" / "img" / "ppa_sky130.png")
    readme = ROOT / "README.md"
    text = readme.read_text(encoding="utf-8")
    head, rest = text.split(BEGIN, 1)
    readme.write_text(f"{head}{BEGIN}\n{table(data)}\n{END}{rest.split(END, 1)[1]}", encoding="utf-8", newline="\n")
    print(table(data))


if __name__ == "__main__":
    main()
