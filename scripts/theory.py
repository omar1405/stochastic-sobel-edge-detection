#!/usr/bin/env python3
"""Closed-form error of the SC median stage, checked against the measured PSNR.

    python scripts/theory.py

With one shared random number per lane, the SC median network outputs the
stream of the exact median m, so its only error is the B2S/S2B round trip of
one value. For an input x and stream length T:

- 8-bit maximal LFSR (states 1..255, each once per period). The T numbers of
  a window are T distinct values. If they were a random sample without
  replacement, the count c = #{r < x} would be hypergeometric:
      E[out] = 256 (x - 1) / 255,
      Var[out] = (256/T)^2 T p (1 - p) (255 - T) / 254,  p = (x - 1) / 255.
  The variance falls as 1/T (3 dB per doubling), with the finite-population
  factor (255 - T) / 254 adding to it as T approaches the period. The
  leap-forward LFSR (RNG = 2, every 8th state) follows this bound.
  Consecutive states (RNG = 0) are not a random sample: r' = 2r mod 256 + bit,
  so the comparator bits are positively correlated (for small x, r < x makes
  r' < x likely) and the variance is larger. Its exact error, averaged over the
  255 start phases, is computed by enumeration.
- van der Corput: the T levels are k 256/T, each used once, so the count is
  ceil(x T / 256) and the error is a deterministic rounding of at most 256/T.
  The mean square falls as 1/T^2 (6 dB per doubling).

Writes results/theory.csv and docs/img/theory.png.
"""
from __future__ import annotations

import csv
import pathlib
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "model"))
import img_model as M  # noqa: E402
from test_image import test_card  # noqa: E402

TS = [4, 8, 16, 32, 64, 128, 256]
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
C_LFSR, C_S8, C_VDC = "#257de0", "#f47230", "#00b894"   # categorical slots 1-3


def mse_lfsr(x, T):
    x = np.asarray(x, float)
    if T == 256:
        # A full period plus one repeated state q: the count is x - 1 + [q < x],
        # so the error is -1 + Bernoulli((x - 1) / 255).
        return np.where(x > 0, 1 - (x - 1) / 255, 0.0)
    p = np.clip((x - 1) / 255, 0, 1)
    mean = 256 * p
    var = (256 / T) ** 2 * T * p * (1 - p) * (255 - T) / 254
    return (mean - x) ** 2 + var


def mse_lfsr_consecutive(T, seed=0xC3):
    """Exact MSE per input value 0..255 for T consecutive LFSR states, averaged
    over all 255 start phases (windows start at n*T, and gcd(T, 255) = 1)."""
    import sc_model as S
    seq = S.lfsr_period(8, S.DATA_TAPS, seed)
    n = len(seq)
    r = seq[(np.arange(n)[:, None] + np.arange(T)[None, :]) % n]
    xs = np.arange(256)
    c = (r[:, :, None] < xs[None, None, :]).sum(1)
    out = np.minimum(255, c * 256 // T)
    return ((out - xs[None, :]) ** 2).mean(0)


def mse_vdc(x, T):
    x = np.asarray(x, float)
    out = np.minimum(255, np.ceil(x * T / 256) * 256 / T)
    return (out - x) ** 2


def psnr(mse):
    return float("inf") if mse == 0 else 10 * np.log10(255.0 ** 2 / mse)


def main():
    img = test_card(256, noise=True)
    m = M.median(img).astype(float)          # the values the median stage carries
    measured = {}
    with open(ROOT / "results" / "accuracy.csv", newline="") as f:
        for r in csv.DictReader(f):
            measured[(r["rng"], int(r["T"]))] = float(r["psnr_median"])
    hist = np.bincount(m.astype(int).ravel(), minlength=256) / m.size
    rows = []
    for T in TS:
        rows.append(dict(T=T,
                         sampling_model=psnr(mse_lfsr(m, T).mean()),
                         s8_measured=measured.get(("LFSR, stride 8", T)),
                         consecutive_model=psnr((mse_lfsr_consecutive(T) * hist).sum()),
                         lfsr_measured=measured.get(("LFSR", T)),
                         vdc_model=psnr(mse_vdc(m, T).mean()),
                         vdc_measured=measured.get(("van der Corput", T))))
    with open(ROOT / "results" / "theory.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        for r in rows:
            w.writerow({k: (f"{v:.2f}" if isinstance(v, float) else v) for k, v in r.items()})
    for r in rows:
        print({k: (round(float(v), 2) if v is not None else v) for k, v in r.items()})

    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, ax = plt.subplots(figsize=(6.4, 4))
    cap = 60
    for model, meas, col, name in (
            ("consecutive_model", "lfsr_measured", C_LFSR, "LFSR, consecutive states (enumerated)"),
            ("sampling_model", "s8_measured", C_S8, "LFSR, stride 8 (random-sampling formula)"),
            ("vdc_model", "vdc_measured", C_VDC, "van der Corput (rounding formula)")):
        ax.plot(TS, [min(r[model], cap) for r in rows], "-", color=col, lw=2, label=name)
        ax.plot(TS, [min(r[meas], cap) for r in rows], "o", color=col, ms=7, mfc="white", mew=2)
    ax.plot([], [], "o", color=INK2, ms=7, mfc="white", mew=2, label="measured (bit-exact RTL model)")
    ax.set_xscale("log", base=2)
    ax.set_xticks(TS)
    ax.set_xticklabels([str(t) for t in TS])
    ax.set_xlabel("bitstream length T", color=INK2)
    ax.set_ylabel("median stage PSNR (dB)", color=INK2)
    ax.set_title("SC median: closed-form error against measurement", loc="left", fontsize=11,
                 color=INK)
    ax.text(256, cap - 1.5, "exact", fontsize=8, color=INK2, ha="center", va="top")
    ax.grid(True, color=GRID, lw=0.8)
    ax.tick_params(colors=INK2, labelsize=9)
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.legend(fontsize=8, frameon=False, loc="upper left")
    fig.tight_layout()
    fig.savefig(ROOT / "docs" / "img" / "theory.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    main()
