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
- **In the 2026 runs the line buffers decide the cost.** They are 72–97% of the ASAP7 area, and energy per pixel follows the clocks per pixel K = T/P: every K = 8 design costs about 128 pJ and every K = 1 design about 17 pJ, like the binary design (16 pJ). The deterministic 64/8 design matches the binary LUT count on a Zynq UltraScale+ (922 against 923) at edge F1 = 0.95, but at one sixth of the pixel rate. At equal edge quality the binary design is still the cheapest per pixel.
- **A SKY130 layout confirms the ranking.** At 250 MHz and one pixel per clock, SC 64/64 takes 132 pJ per pixel against 142 pJ for the 8-bit binary design, and 92 pJ for a 4-bit binary design with equally good edges (F1 0.95 and 0.96). See [SKY130 layout](#sky130-layout-at-250-mhz).
- **Under bit flips, SC finally has a niche.** SC tolerates flip rates up to about √3·ε, binary only about 3ε². On a Zynq UltraScale+ with block-RAM line buffers, binary is cheaper almost everywhere, because 4-bit binary prunes as well as T = 64 SC. SC wins on LUTs (up to 34% fewer) only at 10–20% edge error and 0.1–0.3% bit-flip rates, where binary needs TMR. See [Error and fault tolerance](#error-and-fault-tolerance).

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

The designs were run in December 2026 on CMC VCAD: Vivado (Zynq UltraScale+ ZU7EV, placed and routed), Quartus Pro (Agilex 3, fitted) and Design Compiler (ASAP7, synthesis). Each holds three line buffers for 256-pixel rows, built from flip-flops.

- **Area:** the line buffers are 72–97% of the ASAP7 area in every design except 256/256, so the SC datapath changes the total by little. On its own, the deterministic 64/8 datapath is 207 µm², against 322 µm² for the binary median, Gaussian and Sobel datapaths, and it has no random source.
- **Energy:** the line buffers are clocked on every cycle, so a design that spends K clocks per pixel pays K times their energy. Clock gating between pixels removes part of that cost; the SKY130 results below include it.
- **Quality at a given cost:** at K = 8 the random source decides the edge map: F1 = 0.95 (64/8) and 0.98 (256/32) with the deterministic source, against 0.21 and 0.96 with the 2023 LFSRs.

<!-- PPA-SC:BEGIN -->
| Design (T/P) | Edge F1 | Vivado LUT | Vivado Mpx/s | Agilex 3 ALM | Agilex 3 Mpx/s | ASAP7 area (µm²) | line buffers | ASAP7 Mpx/s | ASAP7 pJ/pixel |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| Binary | 1.00 | 923 | 379.1 | 653 | 252.2 | 7,233 | 96% | 2,941.3 | 16.26 |
| SC 16/1 | 0.18 | 640 | 31.8 | 529 | 17.3 | 7,370 | 97% | 186.1 | 256.10 |
| SC 16/16 | 0.18 | 2,521 | 494.8 | 1,914 | 243.2 | 7,744 | 89% | 2,840.7 | 16.07 |
| SC 64/1 | 0.21 | 738 | 8.5 | 553 | 4.8 | 7,035 | 97% | 45.2 | 1,026.26 |
| SC 64/8 | 0.21 | 1,616 | 63.5 | 1,208 | 35.2 | 7,721 | 93% | 371.8 | 128.52 |
| SC 64/64 | 0.21 | 8,928 | 451.7 | 6,519 | 243.2 | 9,434 | 72% | 2,193.0 | 16.59 |
| SC 256/1 | 0.96 | 802 | 2.1 | 586 | 1.2 | 7,165 | 97% | 11.5 | 4,111.25 |
| SC 256/8 | 0.96 | 1,698 | 16.2 | 1,242 | 9.1 | 7,363 | 93% | 91.7 | 515.70 |
| SC 256/32 | 0.96 | 4,780 | 60.3 | 3,471 | 32.7 | 8,404 | 82% | 299.5 | 130.42 |
| SC 256/256 | 0.96 | 34,032 | 340.5 | 25,008 | 173.5 | 16,604 | 40% | 1,625.8 | 18.56 |
| SC 64/8 van der Corput | 0.93 | 943 | 59.5 | 722 | 34.8 | 7,352 | 97% | 370.7 | 128.08 |
| SC 256/32 van der Corput | 0.96 | 2,057 | 62.1 | 1,475 | 33.5 | 7,503 | 93% | 288.8 | 129.13 |
| SC 64/8 LFSR, stride 8 | 0.26 | 1,718 | 62.9 | 1,289 | 34.4 | 7,974 | 92% | 371.7 | 130.13 |
| SC 64/8 deterministic | 0.95 | 922 | 61.5 | 691 | 35.9 | 7,265 | 97% | 369.9 | 127.73 |
| SC 256/32 deterministic | 0.98 | 1,799 | 60.1 | 1,339 | 35.3 | 7,321 | 94% | 294.0 | 128.19 |

Every design processes 256 x 256 frames with replicate padding. Mpx/s is Fmax / K, where K = T/P clocks per pixel (1 for the binary design). Vivado: xczu7ev, placed and routed. Agilex 3: Quartus Pro, fitted. ASAP7: Design Compiler synthesis only, RVT TT; energy per pixel = K x (dynamic power / clock + leakage / Fmax), with default switching activity, so compare designs with each other rather than with other papers. "line buffers" is their share of the ASAP7 area; they are the same in every design.

![Energy per pixel against edge quality](docs/img/ppa_energy.png)

![ASAP7 area by block](docs/img/ppa_area.png)
<!-- PPA-SC:END -->

### SKY130 layout at 250 MHz

These designs went through synthesis, place and route on the open SkyWater 130 nm process, with a 250 MHz clock. The power comes from a simulation of the routed netlist on 16 rows of the noisy test card, and the pixels of that simulation match the Python model in every design.

- **Energy:** with one pixel per clock, SC 64/64 takes 132 pJ per pixel and the 8-bit binary design 142 pJ, at an edge F1 of 0.95. But the 4-bit binary design reaches 0.96 with 92 pJ, so lower precision in binary is still the better trade.
- **Clocks per pixel:** the line buffers move data once per pixel, and their clocks are gated in between. They still take 2.6 to 2.9 times the energy at K = 8, because the clock tree and the control logic run all the time.
- **Random source:** the LFSR version of SC 64/8 needs 2.5 times the datapath area and 3.6 times the datapath energy of the deterministic one, and its edges are far worse.
- **Line buffers:** a row of 256 pixels is short for an SRAM macro. SRAM takes less energy than flip-flops but more area: 16% less and 22% more in the binary design, 26% less and 32% more in SC 64/8.

<!-- SKY130:BEGIN -->
| Design (T/P) | Line buffers | Edge F1 | Mpx/s | Slack (ns) | Cell area (µm²) | Datapath area (µm²) | Power (mW) | Energy (pJ/pixel) | Datapath energy (pJ/pixel) |
|---|---|--:|--:|--:|--:|--:|--:|--:|--:|
| Binary, 8 bits | flip-flops | 1.00 | 250.0 | 0.05 | 378,278 | 20,742 | 42.0 | 168 | 51 |
| SC 64/8 deterministic | flip-flops | 0.95 | 31.2 | 0.07 | 343,274 | 11,960 | 15.6 | 499 | 160 |
| Binary, 8 bits | SRAM | 1.00 | 250.0 | 0.00 | 462,400 | 20,586 | 35.6 | 142 | 44 |
| Binary, 4 bits | SRAM | 0.96 | 250.0 | 0.06 | 440,914 | 10,603 | 22.9 | 92 | 20 |
| SC 64/8 LFSR | SRAM | 0.21 | 31.2 | 0.06 | 471,988 | 31,574 | 20.5 | 657 | 395 |
| SC 64/8 deterministic | SRAM | 0.95 | 31.2 | 0.01 | 453,284 | 12,368 | 11.5 | 368 | 109 |
| SC 16/16 deterministic | SRAM | 0.49 | 250.0 | 0.05 | 451,774 | 11,511 | 27.8 | 111 | 21 |
| SC 64/64 deterministic | SRAM | 0.95 | 250.0 | 0.03 | 469,323 | 29,158 | 33.0 | 132 | 40 |
| SC 256/32 deterministic | SRAM | 0.98 | 31.2 | 0.04 | 465,323 | 24,856 | 13.3 | 425 | 164 |
<!-- SKY130:END -->

![SKY130 energy per pixel and cell area](docs/img/ppa_sky130.png)

Cells: `sky130_fd_sc_hd` at 25 °C and 1.80 V. Tools: Cadence Genus and Innovus. Line-buffer SRAM: the open macro `sram22_64x32m4w8`. Every layout has no design-rule violations in the router's check and no open signal nets. Every layout meets the 4 ns clock. Timing covers the typical corner only, so this is not a sign-off result. See [the flow](ppa/README.md#sky130-flow).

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
| `be_w256` | DW=8, IMG_W=256, IMG_H=256, PAD=1, NSTAGES=3, STAGES=6'b111001 | 923 (215 as RAM) | 1,029 | 379 | 653, 3 M20K | 1,429 | 252 | 7,232.8 | 2,941 | 54,198.2 |
| `sc_T16_P1` | T=16, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 640 (144 as RAM) | 749 | 509 | 529, 3 M20K | 1,071 | 277 | 7,370.5 | 2,978 | 53,352.6 |
| `sc_T16_P16` | T=16, P=16, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 2,521 (144 as RAM) | 814 | 495 | 1,914, 3 M20K | 1,322 | 243 | 7,744.1 | 2,841 | 53,578.4 |
| `sc_T64_P1` | T=64, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 738 (176 as RAM) | 877 | 542 | 553, 3 M20K | 1,074 | 310 | 7,035.1 | 2,892 | 53,450.3 |
| `sc_T64_P8` | T=64, P=8, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 1,616 (176 as RAM) | 901 | 508 | 1,208, 3 M20K | 1,355 | 282 | 7,721.0 | 2,974 | 53,549.7 |
| `sc_T64_P64` | T=64, P=64, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 8,928 (176 as RAM) | 1,314 | 452 | 6,519, 3 M20K | 2,550 | 243 | 9,433.9 | 2,193 | 55,285.9 |
| `sc_T256_P1` | T=256, P=1, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 802 (192 as RAM) | 950 | 548 | 586, 3 M20K | 1,144 | 304 | 7,164.9 | 2,936 | 53,531.1 |
| `sc_T256_P8` | T=256, P=8, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 1,698 (192 as RAM) | 974 | 517 | 1,242, 3 M20K | 1,385 | 292 | 7,362.7 | 2,934 | 53,717.4 |
| `sc_T256_P32` | T=256, P=32, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 4,780 (192 as RAM) | 1,143 | 482 | 3,471, 3 M20K | 4,564 | 262 | 8,403.5 | 2,396 | 54,340.4 |
| `sc_T256_P256` | T=256, P=256, RNG=0, IMG_W=256, IMG_H=256, PAD=1 | 34,032 (192 as RAM) | 2,943 | 340 | 25,008, 3 M20K | 9,360 | 173 | 16,604.4 | 1,626 | 61,868.8 |
| `sc_T64_P8_vdc` | T=64, P=8, RNG=1, IMG_W=256, IMG_H=256, PAD=1 | 943 (176 as RAM) | 856 | 476 | 722, 3 M20K | 1,116 | 279 | 7,351.7 | 2,966 | 53,367.8 |
| `sc_T256_P32_vdc` | T=256, P=32, RNG=1, IMG_W=256, IMG_H=256, PAD=1 | 2,057 (192 as RAM) | 1,026 | 497 | 1,475, 3 M20K | 1,338 | 268 | 7,503.3 | 2,310 | 53,800.6 |
| `sc_T64_P8_s8` | T=64, P=8, RNG=2, IMG_W=256, IMG_H=256, PAD=1 | 1,718 (176 as RAM) | 1,048 | 503 | 1,289, 3 M20K | 1,594 | 275 | 7,974.4 | 2,973 | 54,219.7 |
| `sc_T64_P8_det` | T=64, P=8, RNG=3, IMG_W=256, IMG_H=256, PAD=1 | 922 (176 as RAM) | 824 | 492 | 691, 3 M20K | 1,082 | 287 | 7,265.3 | 2,960 | 53,218.0 |
| `sc_T256_P32_det` | T=256, P=32, RNG=3, IMG_W=256, IMG_H=256, PAD=1 | 1,799 (192 as RAM) | 939 | 481 | 1,339, 3 M20K | 1,207 | 282 | 7,320.5 | 2,352 | 53,408.7 |

- **Vivado**: Vivado 2025.2, part `xczu7ev-ffvc1156-2-e`, out-of-context, placed and routed. Fmax is the lowest of three limits: the worst logic path, 1 / (clock period − WNS); the minimum clock period of the cells used, from the pulse-width checks of the timing report; and the 775 MHz limit of the clock buffer (DS925, speed grade -2), which an out-of-context run does not contain.
- **Agilex 3**: Quartus Pro 26.1.0 Build 110, part `A3CU135BB23CE6S`, all ports except the clock as virtual pins, restricted Fmax from the timing analyzer.
- **ASAP7**: Design Compiler `compile_ultra`, ASAP7 7.5T RVT TT 0.7V 25C predictive 7 nm library. Synthesis only (no placement or wires), so the Fmax is optimistic. Power uses the tool's default switching activity, so treat it as a relative figure.
- n/a means the run is missing or failed. Raw reports stay on the VM; the CSV files are in [`ppa/results/`](ppa/results/).
<!-- PPA-TABLE:END -->

</details>

## Error and fault tolerance

[docs/fault_tolerance.md](docs/fault_tolerance.md) asks how far the design can be pruned before an error budget ε is broken, and where SC then beats binary.

- **Tolerance equation.** With T = 2^n and bit flips at rate f, the mean squared error of one value is 1/(3T²) + f/T + f²/3 for SC and 1/(3·4ⁿ) + f/3 for binary. From these follow the shortest stream T*(ε, f), the fewest bits n*(ε, f) and the fault ceilings: SC meets ε up to f ≈ √3·ε, plain binary only up to f ≈ 3ε².
- **Debiased counters.** Removing the known flip bias at each counter cuts the T = 256 edge error at f = 1% from 29% to about 5%.
- **Design space on a Zynq UltraScale+.** Row memories are in block RAM, and 23 designs were placed and routed. Binary is cheaper in 248 of 252 (ε, f, cost, rate) cells, because 4-bit binary prunes as well as T = 64 SC and the line buffers are a shared fixed cost. SC wins on LUTs only at ε = 10–20% and f = 10⁻³ to 3·10⁻³, where binary needs TMR: it uses up to 34% fewer LUTs.

![Win map](docs/img/dse_win.png)

## Running it

You need Python 3 with numpy, pillow, matplotlib and pytest, plus [Icarus Verilog](https://github.com/steveicarus/iverilog). Verilator is needed for `make lint`, and a LaTeX installation for the paper.

```sh
make test        # model unit tests, then 25 RTL configurations against the model
make quick       # 8 RTL configurations (what CI runs on every push)
make lint        # Verilator -Wall on the SC and binary pipelines
make accuracy    # results/accuracy.csv and the figures in docs/img
python scripts/theory.py       # closed-form error against the model
make paper       # paper/paper.pdf
```

A passing regression ends with:

```text
25/25 configurations passed
```

The PPA flow (Vivado, Quartus Pro, Design Compiler, Genus and Innovus) is in [`ppa/`](ppa/). It runs on the CMC VCAD cloud and writes CSV files to `ppa/results/`; `make ppa-report` turns them into the tables above.

## Repository layout

| Path | Contents |
|---|---|
| `rtl/sc/` | `sc_core3x3`, `sc_filter3x3`, `sc_pipeline` |
| `rtl/binary/` | binary median, Gaussian, Sobel and `filter_pipeline` |
| `rtl/common/` | `line_buffer_3x3`, its SRAM option `row_memory_sram`, and `parallel_lfsr` |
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
