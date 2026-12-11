#!/usr/bin/env python3
"""Accuracy of the SC filters against the stream length T.

    python scripts/accuracy.py [--size 256]

Uses the bit-accurate model (identical to the RTL) on the noisy synthetic test
card and writes
  results/accuracy.csv        all numbers
  docs/img/accuracy.png       PSNR per stage and edge-map F1 against T
  docs/img/correlation.png    shared versus independent random numbers
  docs/img/edges.png          edge maps: binary design and SC at several T

Stage PSNR is measured with the stage isolated: every SC stage gets the same
input as the ideal stage it is compared with, so the numbers show the error of
that stage alone. The edge F1 compares the full SC pipeline with the binary
(BE) pipeline, pixel by pixel.
"""
from __future__ import annotations

import argparse
import csv
import pathlib
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "model"))
sys.path.insert(0, str(ROOT / "scripts"))
import img_model as M  # noqa: E402
import sc_model as S  # noqa: E402
from test_image import test_card  # noqa: E402

TS = [4, 8, 16, 32, 64, 128, 256]
TH_BINARY = 128            # edge threshold on |Gx|+|Gy| (binary design)
TH_SC = TH_BINARY // 8     # same threshold on the SC scale (SAD/8)
RNG_NAMES = {0: "LFSR", 2: "LFSR, stride 8", 1: "van der Corput", 3: "deterministic"}
RNG_ORDER = (0, 2, 1, 3)
C_RNG = {0: "#257de0", 2: "#f47230", 1: "#00b894", 3: "#f2a600"}   # categorical slots 1-4
M_RNG = {0: "o", 2: "s", 1: "D", 3: "^"}

INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
C_STAGE = {"median": "#257de0", "gaussian": "#f47230", "sobel": "#00b894"}


def psnr(a, b):
    mse = np.mean((np.asarray(a, float) - np.asarray(b, float)) ** 2)
    return float("inf") if mse == 0 else 10 * np.log10(255.0 ** 2 / mse)


def f1(pred, ref):
    p, r = pred > 0, ref > 0
    tp = np.sum(p & r)
    if tp == 0:
        return 0.0
    prec, rec = tp / p.sum(), tp / r.sum()
    return float(2 * prec * rec / (prec + rec))


def study(img):
    rows = []
    # Inputs of each isolated stage, and the ideal outputs they are compared with.
    med_in = img
    gau_in = M.median(img)
    sob_in = M.gaussian(gau_in)
    ref = {"median": S.ideal_median(med_in), "gaussian": S.ideal_gaussian(gau_in),
           "sobel": S.ideal_sobel_sad(sob_in)}
    edges_be = M.sobel(M.gaussian(M.median(img)), threshold=TH_BINARY)
    edges_sad = np.where(S.ideal_pipeline(img, sad=True)[2] >= TH_SC, 255, 0)
    for rng in RNG_ORDER:
        for T in TS:
            if rng == 3 and T < 16:      # the counter select needs T >= 16 (Gaussian)
                continue
            row = dict(T=T, rng=RNG_NAMES[rng])
            row["psnr_median"] = psnr(S.sc_filter(med_in, "median", T, rng), ref["median"])
            row["psnr_gaussian"] = psnr(S.sc_filter(gau_in, "gaussian", T, rng), ref["gaussian"])
            row["psnr_sobel"] = psnr(S.sc_filter(sob_in, "sobel", T, rng), ref["sobel"])
            sc_edges = S.sc_pipeline(img, T, rng, thresh=TH_SC)
            row["f1_vs_binary"] = f1(sc_edges, edges_be)
            if rng == 0:
                row["psnr_median_indep"] = psnr(
                    S.sc_filter(med_in, "median", T, 0, independent=True), ref["median"])
                row["psnr_sobel_indep"] = psnr(
                    S.sc_filter(sob_in, "sobel", T, 0, independent=True), ref["sobel"])
            rows.append(row)
            print({k: (round(v, 2) if isinstance(v, float) else v) for k, v in row.items()})
    return rows, f1(edges_sad, edges_be), edges_be


def plot_accuracy(rows, f1_sad, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    fig, axs = plt.subplots(2, 2, figsize=(10.5, 7.2))
    cap = 60
    for ax, (stage, letter) in zip(axs.flat, (("median", "A"), ("gaussian", "B"), ("sobel", "C"))):
        for rng in RNG_ORDER:
            pts = [(r["T"], min(r[f"psnr_{stage}"], cap)) for r in rows if r["rng"] == RNG_NAMES[rng]]
            ax.plot(*zip(*pts), "-", marker=M_RNG[rng], color=C_RNG[rng], ms=5, lw=2,
                    label=RNG_NAMES[rng])
        ax.set_title(f"{letter}. {stage.capitalize()} stage alone", loc="left", fontsize=11,
                     color=INK)
        ax.set_ylabel("PSNR against the ideal stage (dB)", color=INK2)
        ax.set_ylim(8, cap + 3)
    axs[0, 0].text(256, cap + 1, "exact", fontsize=8, color=INK2, ha="center", va="bottom")
    b = axs[1, 1]
    for rng in RNG_ORDER:
        pts = [(r["T"], r["f1_vs_binary"]) for r in rows if r["rng"] == RNG_NAMES[rng]]
        b.plot(*zip(*pts), "-", marker=M_RNG[rng], color=C_RNG[rng], ms=5, lw=2,
               label=RNG_NAMES[rng])
    b.axhline(f1_sad, color=INK2, lw=1, ls=":")
    b.text(4.2, f1_sad + 0.01, f"limit of the SAD approximation: {f1_sad:.3f}",
           fontsize=8, color=INK2, va="bottom")
    b.set_title("D. Edge map of the SC pipeline vs the binary design", loc="left",
                fontsize=11, color=INK)
    b.set_ylabel("F1 score", color=INK2)
    b.set_ylim(0, 1.05)
    for ax in axs.flat:
        ax.set_xscale("log", base=2)
        ax.set_xticks(TS)
        ax.set_xticklabels([str(t) for t in TS])
        ax.set_xlabel("bitstream length T", color=INK2)
        ax.grid(True, color=GRID, lw=0.8)
        ax.tick_params(colors=INK2, labelsize=9)
        for sp in ("top", "right"):
            ax.spines[sp].set_visible(False)
    axs[0, 0].legend(fontsize=8, frameon=False, loc="upper left")
    b.legend(fontsize=8, frameon=False, loc="lower right")
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def plot_correlation(rows, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    lf = [r for r in rows if r["rng"] == "LFSR"]
    fig, ax = plt.subplots(figsize=(6.4, 4))
    for stage, col in (("median", C_STAGE["median"]), ("sobel", C_STAGE["sobel"])):
        ax.plot(TS, [r[f"psnr_{stage}"] for r in lf], "-o", color=col, lw=2, ms=5,
                label=f"{stage}: one shared random number (correlated)")
        ax.plot(TS, [r[f"psnr_{stage}_indep"] for r in lf], ":o", color=col, lw=2, ms=5,
                mfc="white", label=f"{stage}: one random number per pixel (independent)")
    ax.set_xscale("log", base=2)
    ax.set_xticks(TS)
    ax.set_xticklabels([str(t) for t in TS])
    ax.set_xlabel("bitstream length T", color=INK2)
    ax.set_ylabel("PSNR against the ideal stage (dB)", color=INK2)
    ax.set_title("Median and Sobel need correlated streams", loc="left", fontsize=11, color=INK)
    ax.grid(True, color=GRID, lw=0.8)
    ax.tick_params(colors=INK2, labelsize=9)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.legend(fontsize=8, frameon=False)
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def plot_edges(img, edges_be, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    panels = [(img, "input (noisy test card)"), (edges_be, "binary design")]
    for T, rng in ((16, 0), (64, 0), (128, 0), (64, 3)):
        panels.append((S.sc_pipeline(img, T, rng, thresh=TH_SC),
                       f"SC, T = {T}, {RNG_NAMES[rng]}"))
    fig, axs = plt.subplots(1, len(panels), figsize=(2.6 * len(panels), 3))
    for ax, (im, title) in zip(axs, panels):
        ax.imshow(im, cmap="gray", vmin=0, vmax=255, interpolation="nearest")
        ax.set_title(title, fontsize=9, color=INK)
        ax.axis("off")
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--size", type=int, default=256)
    a = ap.parse_args()
    img = test_card(a.size, noise=True)
    rows, f1_sad, edges_be = study(img)
    (ROOT / "results").mkdir(exist_ok=True)
    keys = list(rows[0].keys())
    with open(ROOT / "results" / "accuracy.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys, lineterminator="\n", restval="")
        w.writeheader()
        for r in rows:
            w.writerow({k: (f"{v:.3f}" if isinstance(v, float) else v) for k, v in r.items()})
    print(f"F1 of the ideal SAD pipeline against the binary design: {f1_sad:.3f}")
    img_dir = ROOT / "docs" / "img"
    img_dir.mkdir(parents=True, exist_ok=True)
    plot_accuracy(rows, f1_sad, img_dir / "accuracy.png")
    plot_correlation(rows, img_dir / "correlation.png")
    plot_edges(img, edges_be, img_dir / "edges.png")
    print("wrote results/accuracy.csv and docs/img/{accuracy,correlation,edges}.png")


if __name__ == "__main__":
    main()
