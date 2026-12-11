#!/usr/bin/env python3
"""Write the LaTeX tables of paper/ from the CSV results.

    python scripts/paper_tables.py

Reads results/accuracy.csv, results/fyp2023_asic.csv and, when present,
results/ppa_sc.csv (from scripts/ppa_sc.py). Writes paper/tables/*.tex.
"""
from __future__ import annotations

import csv
import math
import pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]
OUT = ROOT / "paper" / "tables"
RNGS = ["LFSR", "LFSR, stride 8", "van der Corput", "deterministic"]
SHORT = {"LFSR": "LFSR", "LFSR, stride 8": "LFSR, stride 8", "van der Corput": "van der Corput",
         "deterministic": "Deterministic"}


def rows(name):
    p = ROOT / "results" / name
    if not p.exists():
        return []
    with open(p, newline="") as f:
        return list(csv.DictReader(f))


def num(x, nd=1):
    try:
        v = float(x)
    except (TypeError, ValueError):
        return "--"
    if math.isinf(v):
        return r"$\infty$"
    return f"{v:,.{nd}f}".replace(",", "{,}")


def accuracy():
    data = {(r["rng"], int(r["T"])): r for r in rows("accuracy.csv")}
    ts = sorted({t for _, t in data})
    head = " & ".join(rf"\multicolumn{{4}}{{c}}{{{SHORT[g]}}}" for g in RNGS)
    cm = " ".join(rf"\cmidrule(lr){{{2 + 4 * i}-{5 + 4 * i}}}" for i in range(len(RNGS)))
    sub = " & ".join(["Med & Gau & Sob & F1"] * len(RNGS))
    lines = [r"\begin{tabular}{r" + "rrrr" * len(RNGS) + "}", r"\toprule",
             rf"& {head} \\", cm, rf"$T$ & {sub} \\", r"\midrule"]
    for t in ts:
        cells = []
        for g in RNGS:
            r = data.get((g, t))
            if r is None:
                cells += ["--"] * 4
            else:
                cells += [num(r["psnr_median"]), num(r["psnr_gaussian"]), num(r["psnr_sobel"]),
                          num(r["f1_vs_binary"], 2)]
        lines.append(f"{t} & " + " & ".join(cells) + r" \\")
    lines += [r"\bottomrule", r"\end{tabular}"]
    return "\n".join(lines) + "\n"


def fyp2023():
    keep = [("BE", "", ""), ("SC", "8", "8"), ("SC", "16", "16"), ("SC", "64", "8"),
            ("SC", "64", "64"), ("SC", "256", "8"), ("SC", "256", "32"), ("SC", "256", "256")]
    data = {(r["design"], r["T"], r["P"]): r for r in rows("fyp2023_asic.csv")
            if r["stage"] == "ICC" and r["vt"] == "LVT"}
    lines = [r"\begin{tabular}{lrrrrrr}", r"\toprule",
             r"Design & Area & $P_\mathrm{dyn}$ & $P_\mathrm{leak}$ & $f_\mathrm{px}$ & $E$ & Max \\",
             r"$T/P$ & ($\mu$m$^2$) & (mW) & (mW) & (MHz) & (pJ/px) & (Mpx/s) \\", r"\midrule"]
    for k in keep:
        r = data.get(k)
        if not r:
            continue
        name = "Binary" if k[0] == "BE" else f"SC {k[1]}/{k[2]}"
        lines.append(" & ".join([name, num(r["area_um2"], 0), num(r["dynamic_mW"], 2),
                                 num(r["leakage_mW"], 1), num(r["pixel_clock_MHz"], 1),
                                 num(r["energy_pJ_per_px"], 0), num(r["max_pixel_rate_MHz"], 0)])
                     + r" \\")
    lines += [r"\bottomrule", r"\end{tabular}"]
    return "\n".join(lines) + "\n"


def ppa():
    data = rows("ppa_sc.csv")
    if not any(r.get("asic_area_um2") for r in data):
        return (r"\begin{tabular}{l}\toprule" "\n"
                r"\emph{Pending: run \texttt{make ppa-report} after the VCAD sweep.} \\" "\n"
                r"\bottomrule\end{tabular}" "\n")
    lines = [r"\begin{tabular}{lrrrrrrrrr}", r"\toprule",
             r" & & \multicolumn{2}{c}{Vivado (ZU7EV)} & \multicolumn{2}{c}{Agilex 3}"
             r" & \multicolumn{4}{c}{ASAP7 (synthesis)} \\",
             r"\cmidrule(lr){3-4}\cmidrule(lr){5-6}\cmidrule(lr){7-10}",
             r"Design ($T/P$) & F1 & LUT & Mpx/s & ALM & Mpx/s & Area ($\mu$m$^2$) & Line buf. & Mpx/s & pJ/px \\",
             r"\midrule"]
    for r in data:
        lines.append(" & ".join([r["label"], num(r["edge_f1"], 2), num(r["viv_lut"], 0), num(r["viv_mpx"], 1),
                                 num(r["qua_alm"], 0), num(r["qua_mpx"], 1),
                                 num(r["asic_area_um2"], 0), num(r["lb_share_pct"], 0) + r"\%",
                                 num(r["asic_mpx"], 1), num(r["asic_pj_px"], 2)]) + r" \\")
    lines += [r"\bottomrule", r"\end{tabular}"]
    return "\n".join(lines) + "\n"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in (("accuracy", accuracy), ("fyp2023", fyp2023), ("ppa", ppa)):
        (OUT / f"{name}.tex").write_text(fn(), newline="\n")
        print("wrote", OUT / f"{name}.tex")


if __name__ == "__main__":
    main()
