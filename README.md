# sobel-edge-detector (2023 thesis snapshot)

This is my FYP Verilog project, titled "ASIC/FPGA-based Sobel Edge Detection
using Stochastic Computing (SC) Design".

The project develops two pipelined designs, a conventional binary-encoded (BE)
one and a stochastic-computing (SC) one, and compares them for latency, power,
area and maximum operating frequency.

This commit is the code as it was when I submitted the thesis at Universiti
Teknologi Malaysia in July 2023. It is kept unchanged under the tag
`v1.0-fyp-2023` and the branch `fyp-2023`.

| Folder | Content |
|---|---|
| `rtl/binary/` | BE design: `binary_top.v`, image buffer, median (BMF), Gaussian (BGF) and Sobel (BSO) kernels |
| `rtl/stochastic/` | SC design v4.1, the version synthesized for the thesis: `stochastic_top_vSynopsys.v`, B2S, S2B, parallel LFSR RNGs, SMF, SGF, SSO |
| `tb/` | ModelSim testbenches |
| `quartus/` | Quartus project for the DE10-Lite board (MAX 10) |
| `synopsys/` | Design Compiler, IC Compiler and PrimeTime scripts and constraints (SAED32nm) |
| `docs/figures/` | Thesis figures and their draw.io sources |

The test images, tool reports, netlists and the thesis text are not part of
this snapshot.
