#!/usr/bin/env python3
"""Collect the 2023 thesis ASIC results (SAED32nm, Synopsys DC and ICC) into
results/fyp2023_asic.csv.

    python scripts/fyp2023_results.py SC_REPORTS BE_REPORTS

SC_REPORTS is the folder with DC/<VT>/T<t>/P<p>/*.rpt and ICC/<VT>/T<t>/P<p>/*.rpt,
BE_REPORTS the folder with DC/<VT>/*.rpt and ICC/<VT>/*.rpt. The raw reports
are not in this repository; the CSV is.

The 2023 SC design has two clocks: k_clk for the stochastic side and
b_clk = K x k_clk for the binary side (one pixel per b_clk), K = T/P. Columns:

- pixel_clock_MHz: the constrained pixel rate (1 / b_clk period), at which
  the reported power applies;
- energy_pJ_per_px: (dynamic + leakage power) / pixel_clock_MHz;
- max_pixel_rate_MHz: min(f_b, f_k / K) with f = 1 / (period - worst slack).

Power uses the tools' default switching activity, and the library corner is
SAED32 ss0p95v125c, where leakage dominates.
"""
from __future__ import annotations

import csv
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
VTS = ["LVT", "HVT", "MVT", "MXT"]


def grab(text, pattern, cast=float):
    m = re.search(pattern, text)
    return cast(m.group(1)) if m else None


def power(text):
    dyn = grab(text, r"Total Dynamic Power\s*=\s*([\d.]+)\s*mW")
    leak = grab(text, r"Cell Leakage Power\s*=\s*([\d.]+)\s*mW")
    if leak is None:
        uw = grab(text, r"Cell Leakage Power\s*=\s*([\d.]+)\s*uW")
        leak = uw / 1000 if uw is not None else None
    return dyn, leak


def clocks(d: pathlib.Path, stage: str):
    """Worst slack and period per clock group, from qor.rpt (ICC) or timing.rpt (DC)."""
    out = {}
    qor = d / "qor.rpt"
    if qor.exists():
        t = qor.read_text(errors="ignore")
        for g, body in re.findall(r"Timing Path Group '(\w+)'(.*?)(?=Timing Path Group|\Z)", t, re.S):
            s = grab(body, r"Critical Path Slack:\s*(-?[\d.]+)")
            p = grab(body, r"Critical Path Clk Period:\s*([\d.]+)")
            if s is not None and p:
                out[g] = (p, s)
        return out
    t = (d / "timing.rpt").read_text(errors="ignore")
    for block in re.split(r"\n\s*Startpoint:", t)[1:]:
        g = grab(block, r"Path Group:\s*(\w+)", str)
        s = grab(block, r"slack \((?:MET|VIOLATED)[^)]*\)\s+(-?[\d.]+)")
        m = re.findall(r"clock \w+ \(rise edge\)\s+([\d.]+)", block)
        if g and s is not None and m:
            out[g] = (float(m[-1]), s)
    return out


def row(design, T, P, stage, vt, d: pathlib.Path):
    area = grab((d / "area.rpt").read_text(errors="ignore"), r"Total cell area:\s*([\d.]+)")
    dyn, leak = power((d / "power.rpt").read_text(errors="ignore"))
    ck = clocks(d, stage)
    f = {g: 1000.0 / (p - s) for g, (p, s) in ck.items() if p - s > 0}     # MHz
    if design == "BE":
        rate = f.get("clk")
        pclk = ck.get("clk", (None,))[0]
    else:
        K = T // P
        fb, fk = f.get("b_clk"), f.get("k_clk")
        rate = min(fb, fk / K) if fb and fk else None
        pclk = ck.get("b_clk", (None,))[0]     # b_clk period = K x k_clk period
    # Power is reported at the constraint clocks, so energy per pixel uses the
    # constraint pixel clock (one pixel per b_clk), not the maximum rate.
    energy = (dyn + leak) / (1000.0 / pclk) * 1000 if pclk and dyn is not None and leak is not None else None
    return dict(design=design, T=T or "", P=P or "", stage=stage, vt=vt,
                area_um2=f"{area:.0f}" if area else "",
                dynamic_mW=f"{dyn:.3f}" if dyn is not None else "",
                leakage_mW=f"{leak:.3f}" if leak is not None else "",
                pixel_clock_MHz=f"{1000.0 / pclk:.2f}" if pclk else "",
                energy_pJ_per_px=f"{energy:.0f}" if energy else "",
                max_pixel_rate_MHz=f"{rate:.1f}" if rate else "")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    sc, be = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    rows = []
    for stage in ("DC", "ICC"):
        for vt in VTS:
            d = be / stage / vt
            if (d / "area.rpt").exists():
                rows.append(row("BE", None, None, stage, "MVT" if vt == "MXT" else vt, d))
            for td in sorted((sc / stage / vt).glob("T*"), key=lambda p: int(p.name[1:])):
                for pd in sorted(td.glob("P*"), key=lambda p: int(p.name[1:])):
                    if (pd / "area.rpt").exists():
                        rows.append(row("SC", int(td.name[1:]), int(pd.name[1:]), stage, vt, pd))
    out = ROOT / "results" / "fyp2023_asic.csv"
    out.parent.mkdir(exist_ok=True)
    with open(out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    print(f"wrote {out} ({len(rows)} rows)")


if __name__ == "__main__":
    main()
