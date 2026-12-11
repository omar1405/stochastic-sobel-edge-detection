"""Unit tests of the SC model (model/sc_model.py). The RTL is checked against
the same model by scripts/run_sim.py."""
import itertools
import pathlib
import sys

import numpy as np
import pytest

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "model"))
sys.path.insert(0, str(ROOT / "scripts"))
import img_model as M  # noqa: E402
import sc_model as S  # noqa: E402
from test_image import test_card as make_card  # noqa: E402


def run_net(values, op_lo, op_hi):
    p = list(values)
    for x, y in S.MED9_NET:
        p[x], p[y] = op_lo(p[x], p[y]), op_hi(p[x], p[y])
    return p[4]


def test_network_is_a_median():
    rng = np.random.default_rng(1)
    for _ in range(5000):
        v = rng.integers(0, 256, 9)
        assert run_net(v, min, max) == np.sort(v)[4]


def test_network_on_bits_is_majority():
    for b in itertools.product((0, 1), repeat=9):
        assert run_net(b, lambda a, c: a & c, lambda a, c: a | c) == (sum(b) >= 5)


def test_lfsr_periods_are_maximal():
    assert len(S.lfsr_period(8, S.DATA_TAPS, 0xC3)) == 255
    assert len(S.lfsr_period(16, S.SEL_TAPS, 0xACE1)) == 65535


@pytest.mark.parametrize("T", [2, 4, 16, 256])
def test_vdc_levels_are_a_permutation(T):
    v = S.vdc(T)
    assert sorted(v) == [k * (256 // T) for k in range(T)]


def test_vdc_median_at_full_length_is_exact():
    img = make_card(64, noise=True)
    assert np.array_equal(S.sc_filter(img, "median", 256, rng=1), M.median(img))


@pytest.mark.parametrize("kernel", ["median", "gaussian"])
@pytest.mark.parametrize("c", [0, 1, 77, 128, 254, 255])
def test_flat_image_passes_through(kernel, c):
    # A flat window gives nine identical streams, so every kernel returns the
    # B2S of c; with van der Corput at T = 256 that is c itself.
    img = np.full((6, 7), c)
    assert np.all(S.sc_filter(img, kernel, 256, rng=1) == c)


def test_flat_image_has_no_edges():
    img = np.full((6, 7), 140)
    for rng in (0, 1):
        assert np.all(S.sc_filter(img, "sobel", 64, rng=rng) == 0)


def test_sobel_matches_sad_on_a_step():
    img = np.zeros((8, 8), int)
    img[:, 4:] = 200
    out = S.sc_filter(img, "sobel", 256, rng=1, pad=1)
    ref = S.ideal_sobel_sad(img, pad=1)
    assert np.max(np.abs(out - ref)) <= 12


def test_threshold_gives_binary_map():
    img = make_card(64)
    out = S.sc_filter(img, "sobel", 32, rng=0, thresh=40)
    assert set(np.unique(out)) <= {0, 255}


def test_independent_streams_break_the_median():
    img = make_card(64, noise=True)
    ref = S.ideal_median(img)
    shared = S.sc_filter(img, "median", 256, rng=0)
    indep = S.sc_filter(img, "median", 256, rng=0, independent=True)
    assert np.abs(shared - ref).mean() < 1.5 < np.abs(indep - ref).mean()
