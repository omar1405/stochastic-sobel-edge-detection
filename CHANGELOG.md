# Changelog

## 2.1.0 (2026-12-13)

- Added SKY130 layouts at 250 MHz of five stochastic and three binary designs,
  with power from a simulation of each routed netlist.
- Added `row_memory_sram`, which keeps the two row delays of a line buffer in
  single-port SRAM macros (`LINE_BUFFER_SRAM`). Flip-flops stay the default.

## 2.0.0 (2026)

- Rewrote the SC design as a single-clock streaming pipeline (`sc_core3x3`,
  `sc_filter3x3`, `sc_pipeline`) with the same interface as the binary filters.
- The SC median now shares one random number across the window, which makes it
  an exact majority; the Sobel stage computes (SADx + SADy) / 8 with XOR of
  correlated streams; the Gaussian stage is a 16:1 MUX with exact weights.
- Added four random sources (`RNG`): consecutive-state LFSR (as in 2023),
  van der Corput, every-8th-state LFSR, and a fully deterministic mode.
- Replaced the 2023 binary modules with the shared line buffer, median,
  Gaussian and Sobel modules of the standalone repositories.
- Added a bit-exact Python model, pytest unit tests, a 20-configuration RTL
  regression, Verilator lint and CI.
- Added the accuracy study, the closed-form error model, the 2023 results
  re-normalised to energy per pixel, new figures, PPA scripts for Vivado,
  Quartus Pro and Design Compiler, and a short paper.

## 1.0.0 (2023)

- BEng final-year project at Universiti Teknologi Malaysia: binary and
  stochastic-computing edge detectors, SAED32 ASIC flow (DC, ICC, PT) and a
  DE10-Lite FPGA prototype. Kept on the `fyp-2023` branch and the
  `v1.0-fyp-2023` tag.
