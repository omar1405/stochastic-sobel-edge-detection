#!/usr/bin/env python3
"""Bit-accurate model of the stochastic-computing (SC) filters in rtl/sc/.

The model reproduces sc_core3x3 exactly: the same LFSRs, the same lane logic
and the same count-to-pixel scaling, so the RTL output must match it bit for
bit. It does not model cycles: the result of an SC stage depends only on the
order in which windows are processed (raster order, frame after frame), on T
and on the RNG type, not on the number of lanes P.

  sc_filter(img, kernel, T, rng, ...)   one stage on one or more frames
  sc_pipeline(img, T, rng, ...)         median -> Gaussian -> Sobel
  ideal_*                               floating-point references
"""
from __future__ import annotations

import pathlib
import sys
from functools import lru_cache

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "scripts"))
from img_model import _NP_PAD, windows  # noqa: E402

MEDIAN, GAUSS, SOBEL = 0, 1, 2
KERNELS = {"median": MEDIAN, "gaussian": GAUSS, "sobel": SOBEL}

DATA_TAPS, DATA_W = 0xB8, 8          # x^8 + x^6 + x^5 + x^4 + 1   (XAPP052)
SEL_TAPS, SEL_W = 0xD008, 16         # x^16 + x^15 + x^13 + x^4 + 1 (XAPP052)

# Seeds used by rtl/sc/sc_pipeline.v, stage by stage.
STAGE_SEEDS = {MEDIAN: (0xC3, 0xACE1), GAUSS: (0x5A, 0x1D2B), SOBEL: (0x9E, 0x7F31)}

# Median-of-9 compare-exchange network, same order as NET in sc_core3x3.v.
MED9_NET = [(1, 2), (4, 5), (7, 8), (0, 1), (3, 4), (6, 7), (1, 2), (4, 5), (7, 8),
            (0, 3), (5, 8), (4, 7), (3, 6), (1, 4), (2, 5), (4, 7), (4, 2), (6, 4), (4, 2)]

# Gaussian: 4-bit select -> window index (slot counts 1 2 1 / 2 4 2 / 1 2 1).
GAUSS_SLOT = np.array([0, 1, 1, 2, 3, 3, 4, 4, 4, 4, 5, 5, 6, 7, 7, 8])

# Sobel: 2-bit select -> (Gx pair, Gy pair) with weights 1, 2, 2, 1.
SOBEL_GX = np.array([(2, 0), (5, 3), (5, 3), (8, 6)])
SOBEL_GY = np.array([(6, 0), (7, 1), (7, 1), (8, 2)])


# -----------------------------------------------------------------------------
# Random number sources
# -----------------------------------------------------------------------------
@lru_cache(maxsize=None)
def lfsr_period(width: int, taps: int, seed: int) -> np.ndarray:
    """One full period of the Fibonacci LFSR in parallel_lfsr.v, from seed."""
    mask = (1 << width) - 1
    out, s = [], seed
    while True:
        out.append(s)
        fb = bin(s & taps).count("1") & 1
        s = ((s << 1) | fb) & mask
        if s == seed:
            return np.array(out, dtype=np.int64)


def vdc(T: int) -> np.ndarray:
    """van der Corput sequence: bit-reverse i over log2(T) bits, left-aligned to 8 bits."""
    L = T.bit_length() - 1
    i = np.arange(T)
    rev = np.zeros(T, dtype=np.int64)
    for b in range(L):
        rev |= ((i >> b) & 1) << (L - 1 - b)
    return rev << (8 - L)


def sample_streams(n_windows: int, T: int, rng: int, dseed: int, sseed: int, start: int = 0,
                   independent: bool = False, kernel: int = MEDIAN):
    """Random numbers used for windows start .. start+n_windows-1.

    Returns r (n, T) data numbers and s (n, T) select numbers. Both LFSRs advance
    T states per window, so window n uses states n*T .. n*T+T-1 (rng 0); rng 2
    takes every 8th state of the data LFSR, rng 1 the van der Corput levels;
    rng 3 uses the van der Corput levels and a counter select (see sc_core3x3.v).
    independent=True (model only, not in the RTL) gives each of the nine pixels
    its own phase of the data LFSR, r of shape (n, T, 9): uncorrelated streams.
    """
    idx = (np.arange(start, start + n_windows)[:, None] * T + np.arange(T)[None, :])
    if rng == 0:
        seq = lfsr_period(DATA_W, DATA_TAPS, dseed)
        if independent:
            r = seq[(idx[:, :, None] + 28 * np.arange(9)[None, None, :]) % len(seq)]
        else:
            r = seq[idx % len(seq)]
    elif rng == 2:
        # leap-forward LFSR: lane j takes word 8j+7 of 8P consecutive states
        seq = lfsr_period(DATA_W, DATA_TAPS, dseed)
        r = seq[(8 * idx + 7) % len(seq)]
    else:
        r = np.broadcast_to(vdc(T), (n_windows, T))
    if rng == 3:
        # deterministic select: top QSEL bits of the in-window index t
        L = T.bit_length() - 1
        q = 4 if kernel == GAUSS else 3
        t = np.arange(T)
        s = np.broadcast_to(((t << 4) >> L) >> (4 - q), (n_windows, T))
        return r, s
    sseq = lfsr_period(SEL_W, SEL_TAPS, sseed)
    s = sseq[idx % len(sseq)]
    return r, s


# -----------------------------------------------------------------------------
# Lane logic and S2B
# -----------------------------------------------------------------------------
def lane_bits(win: np.ndarray, r: np.ndarray, s: np.ndarray, kernel: int,
              fault: float = 0.0, frng: np.random.Generator | None = None) -> np.ndarray:
    """Output stream bits (n, T) for windows win (n, 9).

    fault > 0 flips every input stream bit and every output stream bit
    independently with probability `fault` (transient bit-flip model).
    """
    rr = r if r.ndim == 3 else r[:, :, None]
    b = rr < win[:, None, :]                              # B2S, (n, T, 9)
    if fault > 0:
        b ^= frng.random(b.shape) < fault
        return lane_bits_core(b, s, kernel) ^ (frng.random(b.shape[:2]) < fault)
    return lane_bits_core(b, s, kernel)


def lane_bits_core(b: np.ndarray, s: np.ndarray, kernel: int) -> np.ndarray:
    """Kernel logic on B2S bits b (n, T, 9)."""
    if kernel == MEDIAN:
        p = [b[:, :, i] for i in range(9)]
        for x, y in MED9_NET:
            p[x], p[y] = p[x] & p[y], p[x] | p[y]
        return p[4]
    if kernel == GAUSS:
        slot = GAUSS_SLOT[s & 0xF]
        return np.take_along_axis(b, slot[:, :, None], axis=2)[:, :, 0]
    sel = s & 3
    gx = (np.take_along_axis(b, SOBEL_GX[sel][:, :, 0:1], 2) ^
          np.take_along_axis(b, SOBEL_GX[sel][:, :, 1:2], 2))[:, :, 0]
    gy = (np.take_along_axis(b, SOBEL_GY[sel][:, :, 0:1], 2) ^
          np.take_along_axis(b, SOBEL_GY[sel][:, :, 1:2], 2))[:, :, 0]
    return np.where((s >> 2) & 1, gy, gx)


def to_pixel(count: np.ndarray, T: int) -> np.ndarray:
    L = T.bit_length() - 1
    return np.minimum(count << (8 - L), 255)


def debiased_pixel(count: np.ndarray, T: int, fe: float) -> np.ndarray:
    """Undo the mean shift of a stream whose bits flip with probability fe:
    E[c'/T] = q + fe (1 - 2q)  =>  q = (c'/T - fe) / (1 - 2 fe)."""
    q = np.clip((count / T - fe) / (1 - 2 * fe), 0, 1)
    return np.minimum(np.round(q * 256).astype(np.int64), 255)


def effective_flip(kernel: int, f: float) -> float:
    """Flip rate of a stage's output stream when every input and output bit flips with f.

    Gaussian (MUX): one input bit, then the output bit. Sobel (XOR of two input
    bits): odd number of input flips, then the output bit. Median: input flips
    are mostly voted out by the majority, so only the output flip is counted.
    """
    if kernel == SOBEL:
        f2 = 2 * f * (1 - f)
        return f2 * (1 - f) + (1 - f2) * f
    if kernel == GAUSS:
        return 2 * f * (1 - f)
    return f


def sc_filter(frames, kernel, T: int, rng: int = 0, pad: int = 1, dseed: int | None = None,
              sseed: int | None = None, thresh: int = 0, chunk: int = 4096,
              independent: bool = False, fault: float = 0.0, frng=None, debias: float = 0.0):
    """Run one SC stage on a list of frames (or one frame). Returns the same shape."""
    single = isinstance(frames, np.ndarray) and frames.ndim == 2
    frames = [frames] if single else list(frames)
    kernel = KERNELS.get(kernel, kernel)
    ds, ss = STAGE_SEEDS[kernel]
    dseed = ds if dseed is None else dseed
    sseed = ss if sseed is None else sseed
    out, n0 = [], 0
    for img in frames:
        h, w = img.shape
        win = windows(img, pad).reshape(-1, 9)
        res = np.empty(h * w, dtype=np.int64)
        for a in range(0, h * w, chunk):
            wb = win[a:a + chunk]
            r, s = sample_streams(len(wb), T, rng, dseed, sseed, start=n0 + a,
                                  independent=independent, kernel=kernel)
            cnt = lane_bits(wb, r, s, kernel, fault, frng).sum(axis=1)
            res[a:a + chunk] = to_pixel(cnt, T) if debias == 0 else debiased_pixel(cnt, T, debias)
        if thresh > 0:
            res = np.where(res >= thresh, 255, 0)
        out.append(res.reshape(h, w))
        n0 += h * w
    return out[0] if single else out


def sc_pipeline(frames, T: int, rng: int = 0, pad: int = 1, thresh: int = 0, stages: bool = False,
                fault: float = 0.0, frng=None, debias: bool = False):
    """median -> Gaussian -> Sobel, as rtl/sc/sc_pipeline.v (fault: see lane_bits;
    debias: correct each stage's count for the known flip rate, see debiased_pixel)."""
    d = (lambda k: effective_flip(k, fault)) if debias and fault > 0 else (lambda k: 0.0)
    m = sc_filter(frames, MEDIAN, T, rng, pad, fault=fault, frng=frng, debias=d(MEDIAN))
    g = sc_filter(m, GAUSS, T, rng, pad, fault=fault, frng=frng, debias=d(GAUSS))
    s = sc_filter(g, SOBEL, T, rng, pad, thresh=thresh, fault=fault, frng=frng, debias=d(SOBEL))
    return (m, g, s) if stages else s


# -----------------------------------------------------------------------------
# Ideal (floating-point) references of what each SC stage estimates
# -----------------------------------------------------------------------------
def fwindows(img, pad=1):
    """Like img_model.windows but keeps floating-point pixels."""
    p = np.pad(np.asarray(img, float), 1, **_NP_PAD[pad])
    h, w = p.shape[0] - 2, p.shape[1] - 2
    return np.stack([p[dy:dy + h, dx:dx + w] for dy in range(3) for dx in range(3)], axis=2)


def ideal_median(img, pad=1):
    return np.median(fwindows(img, pad), axis=2)


def ideal_gaussian(img, pad=1):
    w = fwindows(img, pad)
    k = np.array([1, 2, 1, 2, 4, 2, 1, 2, 1], float) / 16
    return w @ k


def ideal_sobel_sad(img, pad=1):
    """What the SC Sobel estimates: (SADx + SADy) / 8."""
    w = fwindows(img, pad)
    sadx = abs(w[..., 2] - w[..., 0]) + 2 * abs(w[..., 5] - w[..., 3]) + abs(w[..., 8] - w[..., 6])
    sady = abs(w[..., 6] - w[..., 0]) + 2 * abs(w[..., 7] - w[..., 1]) + abs(w[..., 8] - w[..., 2])
    return (sadx + sady) / 8


def ideal_sobel(img, pad=1):
    """Exact Sobel magnitude (|Gx| + |Gy|) / 8, on the same 0..255 scale."""
    w = fwindows(img, pad)
    gx = (w[..., 2] + 2 * w[..., 5] + w[..., 8]) - (w[..., 0] + 2 * w[..., 3] + w[..., 6])
    gy = (w[..., 6] + 2 * w[..., 7] + w[..., 8]) - (w[..., 0] + 2 * w[..., 1] + w[..., 2])
    return (abs(gx) + abs(gy)) / 8


def ideal_pipeline(img, pad=1, sad=False):
    m = ideal_median(img, pad)
    g = ideal_gaussian(m, pad)
    s = (ideal_sobel_sad if sad else ideal_sobel)(g, pad)
    return m, g, s
