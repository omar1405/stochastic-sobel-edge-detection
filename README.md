# Stochastic vs binary edge detection

[![ci](https://github.com/omar1405/stochastic-sobel-edge-detection/actions/workflows/ci.yml/badge.svg)](https://github.com/omar1405/stochastic-sobel-edge-detection/actions/workflows/ci.yml) ![Verilog-2005](https://img.shields.io/badge/Verilog-2005-blue) ![License: MIT](https://img.shields.io/badge/license-MIT-green)

A median, Gaussian and Sobel edge detector built twice in Verilog: as a pipelined binary design and as a stochastic-computing (SC) design that works on bitstreams. This repository started as my BEng thesis at Universiti Teknologi Malaysia (2023). In 2026 I rebuilt the SC design, worked out where its error comes from, and wrote it up as a [short paper](paper/paper.tex).

![Edge maps of the binary design and of the SC pipeline](docs/img/edges.png)

*Edge maps from the bit-exact model of the RTL on a noisy synthetic test card. The 2023-style LFSR design needs a 128-bit stream for a clean map; the deterministic design gets there at 64 bits.*

## Results at a glance

- **The SC median is exact.** When all nine pixels of a window share one random number, the AND/OR sorting network is a 9-input majority and outputs the bitstream of the true median. The only error left is the conversion of one value to a bitstream and back.
- **The SC Sobel computes a sum of absolute differences.** XOR of correlated streams gives |a − b|, so the stage outputs (SADx + SADy) / 8, which is never smaller than |Gx| + |Gy|. With exact SAD the edge map matches the binary design at F1 = 0.98.
- **The 2023 LFSRs cost about half the stream length.** Consecutive states of a Fibonacci LFSR share 7 of their 8 bits, which costs about 2.5 dB against random sampling. Taking every 8th state removes the loss.
- **Low-discrepancy and deterministic streams change the picture.** A van der Corput data source gains 6 dB per doubling of the stream length T instead of 3 dB. The fully deterministic mode (no random source at all) reaches edge F1 = 0.95 at T = 64, where the 2023-style design reaches 0.21.
- **At equal edge quality, the 2023 SC design used more energy than the binary one.** Re-normalised to energy per pixel, the 2023 SAED32 results favour SC only for short, fully parallel streams (T = P ≤ 32), whose edge maps were unusable with an LFSR.

| Stream length T | 16 | 32 | 64 | 128 | 256 |
|---|--:|--:|--:|--:|--:|
| Edge F1, LFSR (2023 style) | 0.19 | 0.19 | 0.21 | 0.91 | 0.96 |
| Edge F1, LFSR, every 8th state | 0.20 | 0.22 | 0.26 | 0.93 | 0.96 |
| Edge F1, van der Corput | 0.48 | 0.84 | 0.93 | 0.94 | 0.96 |
| Edge F1, deterministic | 0.49 | 0.87 | **0.95** | 0.97 | 0.98 |
| Median PSNR (dB), LFSR / deterministic | 17.0 / 29.1 | 20.1 / 35.7 | 23.6 / 42.6 | 28.3 / 51.2 | 51.2 / exact |

F1 compares the SC edge map with the binary design's, pixel by pixel. All numbers are in [`results/accuracy.csv`](results/accuracy.csv).

## How it works

![One SC stage](docs/img/sc_stage.png)

Each SC stage sits behind the same line buffer as the binary filters and has the same streaming interface, so stages of either kind cascade in any order. For each 3x3 window the stage:

1. Converts the nine pixels into T-bit streams (B2S). Bit t of pixel i is `r_t < x_i`, with one random number `r_t` shared by all nine pixels.
2. Runs the kernel on P stream bits per clock in P identical lanes.
3. Counts the ones of the output stream (S2B) and scales the count back to 8 bits.

A window takes K = T/P clocks. The result depends only on T and the random source; P trades area for throughput. Every stage converts back to binary, so each stage starts from fresh, correlated streams.

![Lane logic of the three kernels](docs/img/sc_kernels.png)

### Random sources

The `RNG` parameter selects the source of the data numbers `r_t` and of the MUX selects:

| `RNG` | Data numbers | MUX select | Notes |
|--:|---|---|---|
| 0 | 8-bit LFSR, consecutive states | 16-bit LFSR | the 2023 approach |
| 1 | van der Corput (bit-reversed counter) | 16-bit LFSR | a window holds every level k·256/T once |
| 2 | 8-bit LFSR, every 8th state | 16-bit LFSR | 8x the XOR unrolling, same period |
| 3 | van der Corput | top bits of the in-window counter | no random source; needs T ≥ 16 for the Gaussian |

In mode 3 the pairs (t/T, r_t) form a Hammersley point set, so each select value sees an evenly spaced grid of data levels. The [paper](paper/paper.tex) gives the proofs and the closed-form error of each source.

![Closed-form error of the median stage against measurement](docs/img/theory.png)

## Parameters

`sc_filter3x3` (one stage) and `sc_pipeline` (median, Gaussian, Sobel):

| Parameter | Default | Meaning |
|---|---|---|
| `KERNEL` | 0 | `sc_filter3x3` only: 0 median, 1 Gaussian, 2 Sobel |
| `T` | 64 | stream length, a power of 2 from 2 to 256 |
| `P` | 8 | stream bits per clock, a power of 2 from 1 to T |
| `RNG` | 0 | random source, see the table above |
| `THRESH` | 0 | Sobel only: if > 0, output 255 when the result is ≥ `THRESH`, else 0 |
| `IMG_W`, `IMG_H` | 256, 256 | frame size |
| `PAD` | 1 | border mode: 0 zero, 1 replicate, 2 reflect-101 |

The stage accepts one pixel every K = T/P clocks. Keep `valid` low between pixels, or pace the input from a FIFO.

The binary baseline is `filter_pipeline` with `STAGES = 6'b111001` (median, Gaussian, Sobel), built from the same modules as the standalone [median](https://github.com/omar1405/median-filter-3x3), [Gaussian](https://github.com/omar1405/gaussian-filter-3x3) and [Sobel](https://github.com/omar1405/sobel-filter-3x3) repositories.

## PPA

<!-- PPA-SC:BEGIN -->
The 2026 FPGA and ASAP7 results are being produced on the CMC VCAD cloud. Until then, the table below shows the 2023 results.
<!-- PPA-SC:END -->

### 2023 results, re-normalised

The 2023 designs were placed and routed with IC Compiler on SAED32 (LVT, ss0p95v125c). The stochastic part ran at 200 MHz and the binary part at 200/K MHz, so the reported power applies at a pixel rate of 200/K Mpx/s.

| Design (T/P) | Area (µm²) | Power (mW) | Pixel clock (MHz) | Energy (pJ/pixel) | Max pixel rate (Mpx/s) |
|---|--:|--:|--:|--:|--:|
| Binary | 93,280 | 71.1 | 200 | 356 | 556 |
| SC 8/8 | 42,876 | 30.7 | 200 | 153 | 429 |
| SC 16/16 | 63,161 | 44.4 | 200 | 222 | 476 |
| SC 64/8 | 82,364 | 47.0 | 25 | 1,882 | 51 |
| SC 64/64 | 155,438 | 92.2 | 200 | 461 | 413 |
| SC 128/128 | 296,656 | 166.5 | 200 | 833 | 415 |
| SC 256/8 | 108,985 | 60.4 | 6.25 | 9,658 | 12 |
| SC 256/256 | 598,305 | 304.8 | 200 | 1,524 | 355 |

Leakage is 74–97% of the power at this hot corner. Power uses the tools' default switching activity. The full set (21 SC designs, three threshold-voltage flavours, synthesis and place-and-route) is in [`results/fyp2023_asic.csv`](results/fyp2023_asic.csv), parsed from the 2023 reports by [`scripts/fyp2023_results.py`](scripts/fyp2023_results.py).

<details>
<summary>All 2026 PPA runs</summary>

<!-- PPA-TABLE:BEGIN -->
| Config | Parameters | Vivado LUT | Vivado FF | Vivado Fmax (MHz) | Agilex 3 ALM | Agilex 3 FF | Agilex 3 Fmax (MHz) | ASAP7 area (µm²) | ASAP7 Fmax (MHz) | ASAP7 power (µW) |
|---|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| `be_w256` | DW=8, IMG_W=256, IMG_H=256, PAD=1, NSTAGES=3, STAGES=6'b111001 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T16_P1` | T=16, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T16_P16` | T=16, P=16, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P1` | T=64, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P8` | T=64, P=8, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P64` | T=64, P=64, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P1` | T=256, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P8` | T=256, P=8, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P32` | T=256, P=32, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P256` | T=256, P=256, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P8_vdc` | T=64, P=8, RNG=1, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P32_vdc` | T=256, P=32, RNG=1, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P8_s8` | T=64, P=8, RNG=2, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T64_P8_det` | T=64, P=8, RNG=3, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| `sc_T256_P32_det` | T=256, P=32, RNG=3, IMG_W=256, IMG_H=256, PAD=1 | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

- **Vivado**: Vivado, part `xczu7ev-ffvc1156-2-e`, out-of-context, placed and routed. Fmax = 1 / (clock period − WNS), capped by the clock pulse-width limit.
- **Agilex 3**: Quartus Prime Pro, part `Agilex 3`, all ports except the clock as virtual pins, restricted Fmax from the timing analyzer.
- **ASAP7**: Design Compiler `compile_ultra`, ASAP7 7.5T RVT TT 0.7V 25C predictive 7 nm library. Synthesis only (no placement or wires), so the Fmax is optimistic. Power uses the tool's default switching activity, so treat it as a relative figure.
- n/a means the run is missing or failed. Raw reports stay on the VM; the CSV files are in [`ppa/results/`](ppa/results/).
<!-- PPA-TABLE:END -->

</details>

## Running it

You need Python 3 with numpy, pillow, matplotlib and pytest, plus [Icarus Verilog](https://github.com/steveicarus/iverilog). Verilator is needed for `make lint`, and a LaTeX installation for the paper.

```sh
make test        # model unit tests, then 20 RTL configurations against the model
make quick       # 6 RTL configurations (what CI runs on every push)
make lint        # Verilator -Wall on the SC and binary pipelines
make accuracy    # results/accuracy.csv and the figures in docs/img
python scripts/theory.py       # closed-form error against the model
make paper       # paper/paper.pdf
```

A passing regression ends with:

```text
20/20 configurations passed
```

The PPA flow (Vivado, Quartus Pro, Design Compiler) is in [`ppa/`](ppa/). It runs on the CMC VCAD cloud and writes CSV files to `ppa/results/`; `make ppa-report` turns them into the tables above.

## Repository layout

| Path | Contents |
|---|---|
| `rtl/sc/` | `sc_core3x3`, `sc_filter3x3`, `sc_pipeline` |
| `rtl/binary/` | binary median, Gaussian, Sobel and `filter_pipeline` |
| `rtl/common/` | `line_buffer_3x3` and `parallel_lfsr` |
| `model/sc_model.py` | bit-exact Python model of the SC stages |
| `tb/tb_sc.v` | self-checking testbench (one stage or the pipeline) |
| `scripts/` | regression, accuracy study, error model, figures, tables |
| `tests/` | pytest unit tests of the model |
| `paper/` | the 2026 paper (LaTeX) |
| `ppa/` | FPGA and ASIC flow scripts and result CSVs |
| `results/` | accuracy, error-model and 2023 PPA data |

## History

This is my BEng final-year project, *ASIC-Based Sobel Edge Detection Using Parallel Stochastic Design* (Universiti Teknologi Malaysia, 2023). It compared a pipelined binary edge detector with 21 SC designs (T and P from 8 to 256) for latency, power, area and maximum frequency, on SAED32 with Synopsys DC, IC Compiler and PrimeTime, and on a DE10-Lite FPGA board.

The 2023 code is kept unchanged on the [`fyp-2023`](../../tree/fyp-2023) branch and under the tag [`v1.0-fyp-2023`](../../tree/v1.0-fyp-2023). The 2026 version on `main` is a rewrite:

- one clock instead of two clock domains, and the same streaming interface as the binary filters;
- the line buffer, median, Gaussian and Sobel modules shared with the standalone repositories;
- the random-source options, the bit-exact model, the regression and the accuracy study;
- a synthetic test card instead of the photographs used in 2023;
- the paper and the re-normalised 2023 results.

Not included: the thesis PDF (the property of UTM), the SAED32 and ASAP7 library files, and the raw Synopsys reports. See [CHANGELOG.md](CHANGELOG.md).

## Related repositories

| Repository | What it is |
|---|---|
| [image-line-buffer](https://github.com/omar1405/image-line-buffer) | 3x3 window generator with border padding |
| [median-filter-3x3](https://github.com/omar1405/median-filter-3x3) | binary median filter |
| [gaussian-filter-3x3](https://github.com/omar1405/gaussian-filter-3x3) | binary Gaussian filter |
| [sobel-filter-3x3](https://github.com/omar1405/sobel-filter-3x3) | binary Sobel edge detector |
| [image-filter-pipeline](https://github.com/omar1405/image-filter-pipeline) | any chain of the three binary filters |
| [parallel-lfsr](https://github.com/omar1405/parallel-lfsr) | the LFSR generator used here |

## License

MIT. See [LICENSE](LICENSE).

---

Omar Elsayed · [omarelsayed1.com](https://omarelsayed1.com)
