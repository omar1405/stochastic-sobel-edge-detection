"""Tiny block-diagram helper (boxes, arrows, labels) on top of matplotlib.

Coordinates are in pixels with y pointing down, like SVG. save() writes both
an .svg (for the README) and a .png (for quick previews).
Colours follow one palette across all repos so the diagrams read as a set.
"""
from __future__ import annotations

import pathlib

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch  # noqa: E402

PALETTE = {
    "reg": ("#dbeafe", "#1d4ed8"),     # registers: blue
    "logic": ("#dcfce7", "#15803d"),   # combinational logic: green
    "mem": ("#fef3c7", "#b45309"),     # memories: amber
    "io": ("#f3f4f6", "#374151"),      # ports / neutral
    "accent": ("#fce7f3", "#be185d"),  # highlights
}
DPI = 100


class Diagram:
    def __init__(self, w: int, h: int, title: str = ""):
        self.w, self.h = w, h
        self.fig = plt.figure(figsize=(w / DPI, h / DPI), dpi=DPI)
        self.ax = self.fig.add_axes([0, 0, 1, 1])
        self.ax.set_xlim(0, w)
        self.ax.set_ylim(h, 0)
        self.ax.axis("off")
        plt.rcParams["svg.fonttype"] = "none"
        if title:
            self.text(w / 2, 22, title, size=15, weight="bold")

    def box(self, x, y, w, h, label="", kind="logic", sub="", rx=6, size=13):
        fill, stroke = PALETTE[kind]
        self.ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle=f"round,pad=0,rounding_size={rx}",
                                         fc=fill, ec=stroke, lw=1.6))
        if label:
            self.text(x + w / 2, y + h / 2 + (-7 if sub else 0), label, size=size)
        if sub:
            self.text(x + w / 2, y + h / 2 + 11, sub, size=10, color="#4b5563")
        return (x, y, w, h)

    def text(self, x, y, s, size=12, weight="normal", color="#111827", anchor="middle"):
        ha = {"middle": "center", "start": "left", "end": "right"}[anchor]
        self.ax.text(x, y, s, fontsize=size * 0.75, fontweight=weight, color=color,
                     ha=ha, va="center", family="DejaVu Sans")

    def arrow(self, pts, label="", color="#374151", dashed=False, width=1.6, lx=None, ly=None):
        ls = (0, (5, 4)) if dashed else "-"
        for (x0, y0), (x1, y1) in zip(pts[:-2], pts[1:-1]):
            self.ax.plot([x0, x1], [y0, y1], color=color, lw=width, ls=ls, solid_capstyle="round")
        (x0, y0), (x1, y1) = pts[-2], pts[-1]
        self.ax.add_patch(FancyArrowPatch((x0, y0), (x1, y1), arrowstyle="-|>", mutation_scale=12,
                                          color=color, lw=width, ls=ls, shrinkA=0, shrinkB=0))
        if label:
            (a0, b0), (a1, b1) = pts[0], pts[1]
            self.text(lx if lx is not None else (a0 + a1) / 2,
                      ly if ly is not None else (b0 + b1) / 2 - 9, label, size=10, color="#4b5563")

    def save(self, path):
        path = pathlib.Path(path)
        self.fig.savefig(path.with_suffix(".svg"), facecolor="white")
        self.fig.savefig(path.with_suffix(".png"), facecolor="white", dpi=DPI * 2)
        plt.close(self.fig)
