#!/usr/bin/env python3
"""Accuracy under transient bit flips: SC streams against binary words.

    python scripts/faults.py [--size 256] [--quick]

Fault model (the one used in the SC fault-tolerance literature, e.g. Qian et al.
2011, Alaghi & Hayes 2013): every data bit that enters or leaves a filter stage
flips independently with probability f. For the SC design these are the nine
input stream bits of every clock and the output stream bit; for the binary
design they are the nine n-bit window pixels and the n-bit output pixel. Line
buffers and control are assumed fault-free in both designs (they hold the same
binary pixels in both, so faults there would hit both alike).

Writes
  results/value_error.csv     one value through B2S + S2B (SC) or an n-bit
                              register (binary): Monte Carlo against the closed
                              forms in docs/fault_tolerance.md
  results/faults.csv          whole pipeline (median -> Gaussian -> Sobel edge
                              map): edge error 1 - F1 against the fault-free
                              8-bit binary design, for SC (T, RNG) and binary
                              (n bits, with and without TMR); the deterministic
                              SC design also with fault-debiased counters
  docs/img/value_error.png, docs/img/faults.png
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
import img_model as M          # noqa: E402
import sc_model as S           # noqa: E402
from test_image import test_card  # noqa: E402

FAULTS = [0.0, 1e-5, 1e-4, 1e-3, 3e-3, 1e-2, 3e-2, 1e-1, 2e-1]
TS = [16, 32, 64, 128, 256]
NS = [4, 5, 6, 7, 8]
SC_RNGS = {0: "LFSR", 3: "deterministic"}
TH_BINARY = 128
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"


# ----------------------------------------------------------------------------- closed forms
def mse_sc_value(x, T, f, det=True):
    """MSE of the SC estimate c'/T of p = x/256 under bit-flip rate f.

    det=True: deterministic thresholds k*256/T (count c = ceil(xT/256));
    det=False: independent uniform thresholds (Bernoulli streams).
    """
    x = np.asarray(x, float)
    p = x / 256
    if det:
        c = np.ceil(x * T / 256) / T
        return (c - p + f * (1 - 2 * c)) ** 2 + f * (1 - f) / T
    return p * (1 - p) * (1 - 2 * f) ** 2 / T + (f * (1 - 2 * p)) ** 2 + f * (1 - f) / T


def mse_bin_value(x, n, f):
    """MSE of an n-bit register holding floor(x / 2^(8-n)), read as a fraction of 1."""
    x = np.asarray(x, int)
    q = x >> (8 - n)
    base = q / 2 ** n - x / 256
    w = 2.0 ** (np.arange(n) - n)                        # bit weights
    bits = (q[:, None] >> np.arange(n)) & 1
    s = np.where(bits == 1, -1.0, 1.0) * w               # signed change if a bit flips
    m1 = f * s.sum(1)                                    # E[sum of flip changes]
    m2 = f * (s ** 2).sum(1) + f * f * (s.sum(1) ** 2 - (s ** 2).sum(1))
    return base ** 2 + 2 * base * m1 + m2


def value_study(g):
    xs = np.arange(256)
    rows = []
    for f in FAULTS[1:]:
        for T in TS:
            thr = (np.arange(T)[::1] * 256 // T)          # sorted deterministic thresholds
            bits = thr[None, :] < xs[:, None]
            trials = 400
            flips = g.random((trials, 256, T)) < f
            c = (bits[None] ^ flips).sum(2) / T
            mc = np.mean((c - xs / 256) ** 2)
            rows.append(dict(kind="SC", size=T, f=f, rmse_mc=np.sqrt(mc),
                             rmse_model=np.sqrt(np.mean(mse_sc_value(xs, T, f)))))
        for n in NS:
            q = xs >> (8 - n)
            trials = 4000
            mask = sum(((g.random((trials, 256)) < f).astype(int) << i) for i in range(n))
            v = (q[None] ^ mask) / 2 ** n
            mc = np.mean((v - xs / 256) ** 2)
            rows.append(dict(kind="binary", size=n, f=f, rmse_mc=np.sqrt(mc),
                             rmse_model=np.sqrt(np.mean(mse_bin_value(xs, n, f)))))
    return rows


# ----------------------------------------------------------------------------- pipeline
def flip_words(a, n, f, g):
    if f <= 0:
        return a
    mask = np.zeros(a.shape, dtype=np.int64)
    for i in range(n):
        mask |= (g.random(a.shape) < f).astype(np.int64) << i
    return a ^ mask


def be_stage(img, kernel, n, f, g, thresh=0):
    """Binary n-bit stage with faults on window inputs and on the output."""
    w = flip_words(M.windows(img, 1).astype(np.int64), n, f, g)
    top = (1 << n) - 1
    if kernel == "median":
        out = np.sort(w, axis=2)[..., 4]
    elif kernel == "gaussian":
        c, e, m, sh = M.GAUSS_DEFAULT
        k = np.array([c, e, c, e, m, e, c, e, c], dtype=np.int64)
        out = np.minimum(((w * k).sum(2) + (1 << (sh - 1))) >> sh, top)
    else:
        gx = (w * M.SOBEL_GX).sum(2)
        gy = (w * M.SOBEL_GY).sum(2)
        mag = np.minimum(np.abs(gx) + np.abs(gy), top)
        edge = (mag >= thresh).astype(np.int64)
        if f > 0:
            edge ^= (g.random(edge.shape) < f)
        return edge * 255
    return flip_words(out, n, f, g)


def be_pipeline(img, n, f, g):
    x = np.asarray(img, np.int64) >> (8 - n)
    m = be_stage(x, "median", n, f, g)
    gg = be_stage(m, "gaussian", n, f, g)
    return be_stage(gg, "sobel", n, f, g, thresh=TH_BINARY >> (8 - n))


def f1(pred, ref):
    p, r = pred > 0, ref > 0
    tp = np.sum(p & r)
    if tp == 0:
        return 0.0
    prec, rec = tp / p.sum(), tp / r.sum()
    return float(2 * prec * rec / (prec + rec))


def tmr(f):
    """Per-bit error after a fault-free majority vote of three copies."""
    return 3 * f * f - 2 * f ** 3


def pipeline_study(img, g, quick=False):
    ref = M.sobel(M.gaussian(M.median(img)), threshold=TH_BINARY)
    faults = FAULTS[::2] if quick else FAULTS
    rows = []
    for f in faults:
        for rng, name in SC_RNGS.items():
            for T in TS:
                for deb in ((False, True) if rng == 3 else (False,)):
                    e = S.sc_pipeline(img, T, rng, thresh=TH_BINARY // 8, fault=f, frng=g,
                                      debias=deb)
                    rows.append(dict(design="SC", variant=name + (", debiased" if deb else ""),
                                     size=T, f=f, f1=f1(e, ref),
                                     mismatch=float(np.mean((e > 0) != (ref > 0)))))
        for n in NS:
            for prot, fe in (("none", f), ("TMR", tmr(f))):
                e = be_pipeline(img, n, fe, g)
                rows.append(dict(design="binary", variant=prot, size=n, f=f, f1=f1(e, ref),
                                 mismatch=float(np.mean((e > 0) != (ref > 0)))))
        print(f"f = {f:g} done", flush=True)
    return rows


# ----------------------------------------------------------------------------- plots
def plot_value(rows, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, axs = plt.subplots(1, 2, figsize=(10, 3.9), sharey=True)
    cols = ["#257de0", "#f47230", "#00b894", "#f2a600", "#8e5cd9"]
    for ax, kind, sizes, lab in ((axs[0], "SC", TS, "T = {}"), (axs[1], "binary", NS, "n = {} bits")):
        for c, sz in zip(cols, sizes):
            rr = [r for r in rows if r["kind"] == kind and r["size"] == sz]
            fs = [r["f"] for r in rr]
            ax.plot(fs, [100 * r["rmse_model"] for r in rr], color=c, lw=2, label=lab.format(sz))
            ax.plot(fs, [100 * r["rmse_mc"] for r in rr], "o", color=c, mfc="white", ms=5)
        ax.set_xscale("log"); ax.set_yscale("log")
        ax.set_xlabel("bit-flip probability f", color=INK2)
        ax.set_title("SC stream (deterministic thresholds)" if kind == "SC" else "binary register",
                     loc="left", fontsize=10, color=INK)
        ax.grid(True, color=GRID, lw=0.8)
        ax.legend(fontsize=8, frameon=False)
        for s in ("top", "right"):
            ax.spines[s].set_visible(False)
        ax.tick_params(colors=INK2, labelsize=8)
    axs[0].set_ylabel("RMS error (% of full scale)", color=INK2)
    fig.suptitle("One value under bit flips: closed form (lines) and Monte Carlo (circles)",
                 x=0.01, ha="left", fontsize=11, color=INK)
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def plot_pipeline(rows, out):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, axs = plt.subplots(1, 3, figsize=(14, 3.9), sharey=True)
    cols = ["#257de0", "#f47230", "#00b894", "#f2a600", "#8e5cd9"]
    panels = ((axs[0], "SC", "deterministic", TS, "SC deterministic, T = {}"),
              (axs[1], "SC", "deterministic, debiased", TS, "debiased, T = {}"),
              (axs[2], "binary", "none", NS, "binary, n = {} bits"))
    for ax, d, v, sizes, lab in panels:
        for c, sz in zip(cols, sizes):
            rr = sorted((r for r in rows if r["design"] == d and r["variant"] == v and r["size"] == sz),
                        key=lambda r: r["f"])
            fs = [max(r["f"], 3e-6) for r in rr]
            ax.plot(fs, [100 * (1 - r["f1"]) for r in rr], "-o", color=c, lw=1.8, ms=4,
                    label=lab.format(sz))
        ax.set_xscale("log"); ax.set_yscale("log")
        ax.set_ylim(0.05, 100)
        ax.set_xlabel("bit-flip probability f  (f = 0 drawn at the left edge)", color=INK2)
        ax.grid(True, color=GRID, lw=0.8)
        ax.legend(fontsize=8, frameon=False, loc="lower right")
        for s in ("top", "right"):
            ax.spines[s].set_visible(False)
        ax.tick_params(colors=INK2, labelsize=8)
    axs[0].set_ylabel("edge error 1 - F1 (%)", color=INK2)
    fig.suptitle("Edge-map error of the whole pipeline under bit flips",
                 x=0.01, ha="left", fontsize=11, color=INK)
    fig.tight_layout()
    fig.savefig(out, dpi=150)
    plt.close(fig)


def write_csv(rows, path):
    with open(path, "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        for r in rows:
            w.writerow({k: (f"{v:.6g}" if isinstance(v, float) else v) for k, v in r.items()})


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--size", type=int, default=256)
    ap.add_argument("--quick", action="store_true")
    a = ap.parse_args()
    g = np.random.default_rng(2026)
    vr = value_study(g)
    write_csv(vr, ROOT / "results" / "value_error.csv")
    plot_value(vr, ROOT / "docs" / "img" / "value_error.png")
    img = test_card(a.size, noise=True)
    pr = pipeline_study(img, g, a.quick)
    write_csv(pr, ROOT / "results" / "faults.csv")
    plot_pipeline(pr, ROOT / "docs" / "img" / "faults.png")
    print("wrote results/{value_error,faults}.csv and docs/img/{value_error,faults}.png")


if __name__ == "__main__":
    main()
