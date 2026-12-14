#!/usr/bin/env python3
"""Simulate the SC RTL with Icarus Verilog and compare it bit for bit with
model/sc_model.py.

    python scripts/run_sim.py            # full regression
    python scripts/run_sim.py --quick    # a few configurations (CI)

The last configurations build the line buffers from SRAM macros instead of
registers (LINE_BUFFER_SRAM, the SKY130 option).

Every configuration streams two frames (random noise and a noisy gradient)
through tb/tb_sc.v. Needs iverilog and vvp on PATH. Exits non-zero on any
mismatch.
"""
from __future__ import annotations

import argparse
import pathlib
import subprocess
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "model"))
sys.path.insert(0, str(ROOT / "scripts"))
import sc_model as S  # noqa: E402
from img_model import write_hex  # noqa: E402

RTL = ["rtl/common/line_buffer_3x3.v", "rtl/common/parallel_lfsr.v",
       "rtl/sc/sc_core3x3.v", "rtl/sc/sc_filter3x3.v", "rtl/sc/sc_pipeline.v"]
RTL_SRAM = ["rtl/common/row_memory_sram.v", "tb/sram22_64x32m4w8.v"]

# (mode, kernel, T, P, rng, thresh, w, h, pad)
FULL = [
    (0, 0, 16, 4, 0, 0, 12, 8, 1), (0, 0, 64, 64, 1, 0, 9, 6, 2), (0, 0, 8, 1, 0, 0, 6, 5, 0),
    (0, 1, 16, 4, 0, 0, 12, 8, 1), (0, 1, 32, 8, 1, 0, 9, 6, 0), (0, 1, 256, 32, 0, 0, 7, 5, 2),
    (0, 2, 16, 4, 0, 0, 12, 8, 1), (0, 2, 64, 16, 1, 40, 9, 6, 1), (0, 2, 2, 2, 0, 0, 5, 4, 2),
    (1, 0, 16, 4, 0, 0, 12, 8, 1), (1, 0, 32, 32, 1, 20, 10, 6, 2), (1, 0, 64, 8, 0, 0, 8, 6, 0),
    (1, 0, 256, 64, 1, 0, 6, 4, 1),
    (0, 0, 32, 4, 2, 0, 9, 6, 1), (0, 2, 16, 16, 2, 0, 8, 5, 2), (1, 0, 64, 8, 2, 16, 8, 6, 1),
    (0, 1, 16, 2, 3, 0, 9, 6, 1), (0, 2, 8, 8, 3, 0, 8, 5, 0), (1, 0, 64, 16, 3, 0, 8, 6, 2),
    (1, 0, 256, 32, 3, 24, 6, 5, 1),
]
# Even widths from 8; 134 and wider use the second macro of a stage.
SRAM = [(0, 0, 16, 16, 0, 0, 8, 7, 1), (0, 1, 16, 4, 3, 0, 10, 6, 2), (1, 0, 32, 32, 3, 20, 12, 8, 1),
        (1, 0, 16, 16, 3, 0, 134, 6, 1), (1, 0, 16, 8, 0, 0, 256, 6, 1)]
QUICK = [FULL[0], FULL[4], FULL[7], FULL[9], FULL[15], FULL[18]]


def frames_for(w, h, seed):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w]
    a = rng.integers(0, 256, size=(h, w))
    b = np.clip((xx * 23 + yy * 11) % 256 + rng.integers(-12, 13, size=(h, w)), 0, 255)
    return [a, b]


def expected(mode, kernel, T, rng, thresh, pad, imgs):
    if mode == 0:
        return S.sc_filter(imgs, kernel, T, rng, pad, thresh=thresh if kernel == S.SOBEL else 0)
    return S.sc_pipeline(imgs, T, rng, pad, thresh=thresh)


def run_one(cfg, build, seed, sram=False):
    mode, kernel, T, P, rng, thresh, w, h, pad = cfg
    imgs = frames_for(w, h, seed)
    tag = f"m{mode}_k{kernel}_T{T}_P{P}_r{rng}_t{thresh}_{w}x{h}_p{pad}" + ("_sram" if sram else "")
    fin, fout, vvp = build / f"{tag}.in.hex", build / f"{tag}.out.hex", build / f"{tag}.vvp"
    write_hex(fin, np.concatenate([i.ravel() for i in imgs]), 8)
    defs = dict(MODE=mode, KERNEL=kernel, T=T, P=P, RNG=rng, THRESH=thresh,
                IMG_W=w, IMG_H=h, PAD=pad, FRAMES=len(imgs), SEED=seed)
    cmd = ["iverilog", "-g2005", "-o", str(vvp)]
    cmd += [f"-Ptb_sc.{k}={v}" for k, v in defs.items()]
    cmd += [f'-Ptb_sc.IN_FILE="{fin.as_posix()}"', f'-Ptb_sc.OUT_FILE="{fout.as_posix()}"']
    if sram:
        cmd.append("-DLINE_BUFFER_SRAM")
    cmd += [str(ROOT / f) for f in RTL + (RTL_SRAM if sram else [])] + [str(ROOT / "tb/tb_sc.v")]
    subprocess.run(cmd, check=True)
    out = subprocess.run(["vvp", "-n", str(vvp)], capture_output=True, text=True, cwd=ROOT).stdout
    ok = "PASS" in out and "ERROR" not in out
    got = [int(l, 16) for l in open(fout) if l.strip()]
    exp = np.concatenate([e.ravel() for e in expected(mode, kernel, T, rng, thresh, pad, imgs)])
    bad = [i for i, (a, b) in enumerate(zip(got, exp)) if a != b]
    if len(got) != len(exp) or bad:
        ok = False
        print(f"  {len(bad)} pixel mismatches (got {len(got)} values, expected {len(exp)})")
        for i in bad[:5]:
            fr, r = divmod(i, w * h)
            print(f"   frame {fr} (x={r % w}, y={r // w}): got {got[i]} expected {exp[i]}")
    print(f"[{'PASS' if ok else 'FAIL'}] {tag}")
    if not ok:
        print(out[-1500:])
    return ok


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--quick", action="store_true")
    a = ap.parse_args()
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    cfgs = QUICK if a.quick else FULL
    sram = SRAM[2:4] if a.quick else SRAM
    n_ok = sum(run_one(c, build, seed=7 + i) for i, c in enumerate(cfgs))
    n_ok += sum(run_one(c, build, seed=70 + i, sram=True) for i, c in enumerate(sram))
    total = len(cfgs) + len(sram)
    print(f"{n_ok}/{total} configurations passed")
    return 0 if n_ok == total else 1


if __name__ == "__main__":
    sys.exit(main())
