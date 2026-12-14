#!/usr/bin/env python3
"""Workload of the SKY130 power runs, and the check of their output.

    python scripts/asic_activity.py --write build/power_image.hex
    python scripts/asic_activity.py --check ppa/runs/be_w256/asic/gate_out.hex ...

--write stores 16 rows of the noisy test card, which ppa/asic/tb_power.v streams
into the routed netlist. --check compares the pixels that came out of a netlist
with the Python model; the parent folders give the configuration name, and
ppa/configs_asic*.txt its parameters.
"""
from __future__ import annotations

import argparse
import pathlib
import sys

import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "model"))
sys.path.insert(0, str(ROOT / "scripts"))
import img_model as M  # noqa: E402
import sc_model as S  # noqa: E402
from test_image import test_card  # noqa: E402

ROWS, FIRST, WIDTH = 16, 40, 256


def workload() -> np.ndarray:
    return test_card(WIDTH, noise=True)[FIRST:FIRST + ROWS]


def parameters() -> dict[str, dict[str, int]]:
    out = {}
    for path in sorted((ROOT / "ppa").glob("configs_asic*.txt")):
        for line in path.read_text().splitlines():
            fields = line.split("#")[0].split()
            if fields:
                out[fields[0]] = {k: int(v) for k, v in (p.split("=") for p in fields[3].split(","))}
    return out


def expected(params: dict[str, int]) -> np.ndarray:
    """Output of the whole frame. Rows past the workload never reach the check."""
    frame = np.zeros((params["IMG_H"], WIDTH), dtype=np.int64)
    frame[:ROWS] = workload()
    if "T" in params:
        return S.sc_pipeline(frame, params["T"], params["RNG"], params["PAD"])
    dw = params["DW"]
    frame >>= 8 - dw
    return M.sobel(M.gaussian(M.median(frame), dw=dw), dw=dw)


def check(path: pathlib.Path) -> bool:
    name = path.resolve().parents[1].name
    got = np.array([int(line, 16) if "x" not in line else -1 for line in path.read_text().split()])
    want = np.asarray(expected(parameters()[name])).ravel()[:len(got)]
    wrong = int(np.sum(got != want))
    # Three stages hold back about one row each.
    ok = wrong == 0 and len(got) > (ROWS - 4) * WIDTH
    print(f"[{'PASS' if ok else 'FAIL'}] {name}: {len(got)} pixels, {wrong} differ from the model")
    return ok


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--write", type=pathlib.Path)
    parser.add_argument("--check", type=pathlib.Path, nargs="+", default=[])
    args = parser.parse_args()
    if args.write:
        args.write.parent.mkdir(parents=True, exist_ok=True)
        args.write.write_text("".join(f"{v:02x}\n" for v in workload().ravel()), newline="\n")
    return 0 if all([check(path) for path in args.check]) else 1


if __name__ == "__main__":
    sys.exit(main())
