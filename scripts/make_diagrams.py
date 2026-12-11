#!/usr/bin/env python3
"""Draw the architecture figures in docs/img (SVG for the README, PNG preview).

    python scripts/make_diagrams.py
"""
from __future__ import annotations

import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
from svgdiag import Diagram  # noqa: E402

IMG = ROOT / "docs" / "img"
GREY = "#4b5563"


def sc_stage():
    g = Diagram(980, 330, "sc_filter3x3: one SC stage (binary pixels in and out)")
    g.box(15, 120, 90, 56, "pixel in", "io", "1 per K clocks")
    g.box(135, 110, 150, 76, "line_buffer_3x3", "mem", "window, FLUSH_GAP = K-1")
    g.arrow([(105, 148), (135, 148)])
    g.box(320, 110, 150, 76, "B2S", "logic", "9 x P comparators")
    g.arrow([(285, 148), (320, 148)], "9 px", lx=302, ly=134)
    g.box(505, 110, 150, 76, "SC kernel", "accent", "P lanes, 1 bit each")
    g.arrow([(470, 148), (505, 148)], "9 x P bits", lx=488, ly=98)
    g.box(690, 110, 150, 76, "S2B", "reg", "popcount + accumulate")
    g.arrow([(655, 148), (690, 148)], "P bits", lx=672, ly=134)
    g.box(870, 120, 95, 56, "pixel out", "io", "count x 256/T")
    g.arrow([(840, 148), (870, 148)])
    g.box(320, 235, 150, 60, "data RNG", "reg", "LFSR or van der Corput")
    g.arrow([(395, 235), (395, 186)], "P numbers r", lx=440, ly=214)
    g.box(505, 235, 150, 60, "select RNG", "reg", "16-bit LFSR")
    g.arrow([(580, 235), (580, 186)], "P selects s", lx=625, ly=214)
    g.text(490, 62, "Each window takes K = T/P clocks: P stream bits per clock, T bits in total. "
                    "All nine pixels share r, so their streams are correlated.", size=11, color=GREY)
    g.save(IMG / "sc_stage.svg")


def kernels():
    g = Diagram(980, 300, "Lane logic of the three SC kernels (b_i = [r < w_i])")
    # median
    g.box(20, 60, 290, 200, "", "io")
    g.text(165, 80, "Median", size=13, weight="bold")
    g.box(45, 100, 240, 60, "19 compare-exchange", "logic", "min = AND, max = OR")
    g.text(165, 190, "With shared r this is a 9-input majority:", size=10, color=GREY)
    g.text(165, 208, "the output stream is the B2S of the exact", size=10, color=GREY)
    g.text(165, 226, "median. Error = stream sampling only.", size=10, color=GREY)
    # gaussian
    g.box(345, 60, 290, 200, "", "io")
    g.text(490, 80, "Gaussian", size=13, weight="bold")
    g.box(370, 100, 240, 60, "16:1 MUX", "accent", "slots 1 2 1 / 2 4 2 / 1 2 1")
    g.text(490, 190, "4-bit uniform select s, independent of r:", size=10, color=GREY)
    g.text(490, 208, "E[out] = sum(w_i x_i) / 16, no constant", size=10, color=GREY)
    g.text(490, 226, "streams and no OR approximation.", size=10, color=GREY)
    # sobel
    g.box(670, 60, 290, 200, "", "io")
    g.text(815, 80, "Sobel", size=13, weight="bold")
    g.box(695, 100, 110, 60, "XOR pairs", "logic", "|w2-w0| ...")
    g.box(830, 100, 105, 60, "2:1 MUX", "accent", "Gx or Gy")
    g.arrow([(805, 130), (830, 130)])
    g.text(815, 190, "Same 2-bit select (weights 1 2 1) for both", size=10, color=GREY)
    g.text(815, 208, "columns: XOR of correlated streams = |a-b|.", size=10, color=GREY)
    g.text(815, 226, "E[out] = (SADx + SADy) / 8.", size=10, color=GREY)
    g.save(IMG / "sc_kernels.svg")


def pipelines():
    g = Diagram(980, 250, "Binary (BE) and stochastic (SC) edge detectors, same stream interface")
    y = 65
    g.text(60, y + 25, "BE", size=13, weight="bold")
    x = 110
    for n, k in (("median3x3", "logic"), ("gaussian3x3", "logic"), ("sobel3x3", "logic")):
        g.box(x, y, 170, 50, n, k, "1 pixel / clock")
        if x > 110:
            g.arrow([(x - 30, y + 25), (x, y + 25)])
        x += 200
    g.box(x, y + 5, 120, 40, "edges", "io")
    g.arrow([(x - 30, y + 25), (x, y + 25)])
    y = 150
    g.text(60, y + 25, "SC", size=13, weight="bold")
    x = 110
    for n, k in (("SC median", "accent"), ("SC Gaussian", "accent"), ("SC Sobel", "accent")):
        g.box(x, y, 170, 50, n, k, "1 pixel / K clocks")
        if x > 110:
            g.arrow([(x - 30, y + 25), (x, y + 25)])
        x += 200
    g.box(x, y + 5, 120, 40, "edges", "io")
    g.arrow([(x - 30, y + 25), (x, y + 25)])
    g.text(490, 228, "Every SC stage converts back to binary (S2B), so each stage regenerates fresh, "
                     "correlated streams.", size=11, color=GREY)
    g.save(IMG / "pipelines.svg")


if __name__ == "__main__":
    IMG.mkdir(parents=True, exist_ok=True)
    sc_stage()
    kernels()
    pipelines()
    print("wrote", ", ".join(p.name for p in sorted(IMG.glob("*.svg"))))
