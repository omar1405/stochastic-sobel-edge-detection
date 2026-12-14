# PPA flow

The PPA numbers in the main README come from four flows on a CMC Microsystems
VCAD Linux VM. The same RTL goes through each tool, with no edits.

| Flow | Tool | Target | Script |
|---|---|---|---|
| FPGA, AMD | Vivado, out-of-context synthesis, place and route | `xczu7ev-ffvc1156-2-e` (ZCU104) | [`vcad/vivado.tcl`](vcad/vivado.tcl) |
| FPGA, Altera | Quartus Prime Pro, synthesis, fit, timing | Agilex 3, largest installed part, fastest grade | [`vcad/quartus.tcl`](vcad/quartus.tcl) |
| ASIC | Design Compiler `compile_ultra` | ASAP7 7.5-track RVT, TT, 0.7 V, 25 °C | [`vcad/dc.tcl`](vcad/dc.tcl) |

The fourth flow is a SKY130 layout, see [SKY130 flow](#sky130-flow).

## Inputs

- [`files.txt`](files.txt): the RTL files, one per line.
- [`configs.txt`](configs.txt): one run per line,
  `NAME TOP FPGA_CLK_NS ASIC_CLK_NS PARAMS`. The clocks are deliberately tight, so
  the tools report the real critical path (Fmax = 1 / (period − worst slack)).

## Run

On a VM with the CMC tool launchers in `/CMC/scripts`:

```bash
export ASAP7_DB_DIR=/path/to/asap7/synopsys-db/tt-rvt   # compiled ASAP7 .db files
bash ppa/vcad/run_ppa.sh                 # all tools, all configs
bash ppa/vcad/run_ppa.sh vivado          # one tool
```

Results land in `ppa/runs/<config>/<tool>/` (logs and reports, not committed) and
`ppa/results/ppa_<tool>.csv` (committed). Then, on any machine:

```bash
make ppa-report    # README tables, docs/img/ppa*.png and results/ppa_sc.csv
```

`scripts/ppa_sc.py` also reads `ppa/runs/<config>/dc/area.rpt` (if you copied the
runs back) to split the ASAP7 area into line buffers, random sources and the SC
datapath, and computes the energy per pixel of each design.

## SKY130 flow

[`asic/run_asic.sh`](asic/run_asic.sh) runs synthesis (Cadence Genus), place and route (Cadence
Innovus), a simulation of the routed netlist (Icarus Verilog) and a power report
with the activity of that simulation. The scripts are shared with
[fpga-ppa-kit](https://github.com/omar1405/fpga-ppa-kit/tree/main/ppa/asic), whose
guide lists the files you need from the PDK. Set `SKY130_DIR` to that folder.

```bash
export SKY130_DIR=/path/to/sky130hd ASIC_KEEP_HIERARCHY=1
export ASIC_TB=$PWD/ppa/asic/tb_power.v
export ASIC_TB_ARGS="+image=$PWD/build/power_image.hex"
python scripts/asic_activity.py --write build/power_image.hex
bash ppa/asic/run_asic.sh                        # line buffers in flip-flops

export ASIC_MACROS=/path/to/sram ASIC_DEFINES=LINE_BUFFER_SRAM
export PPA_FILES_LIST=$PWD/ppa/files_sram.txt PPA_CONFIGS=$PWD/ppa/configs_asic_sram.txt
bash ppa/asic/run_asic.sh                        # line buffers in SRAM macros

python scripts/asic_activity.py --check ppa/runs/*/asic/gate_out.hex
python scripts/ppa_sky130.py                     # table and figure
```

- `ASIC_MACROS` holds the `.lef`, the typical `.lib` and a Verilog model of
  `sram22_64x32m4w8` from [sram22_sky130_macros](https://github.com/ucb-substrate/sram22_sky130_macros).
  [`tb/sram22_64x32m4w8.v`](../tb/sram22_64x32m4w8.v) is a model you can use.
- The workload is rows 40 to 55 of the noisy test card. The testbench records the
  output after the pipeline has filled, and `--check` compares it with the model.
- `sc_T64_P8` with SRAM and `sc_T64_P8_det` with flip-flops ran with
  `ASIC_SETUP_MARGIN=0.12`; with the default of 0.05 they miss the clock by 9 ps.
- Run the two sets one after the other: each call rewrites the result files from
  all finished runs in `ppa/runs`.

## Caveats

- Vivado and Quartus numbers are post-route. Design Compiler numbers are
  post-synthesis only, with no placement or wires, so the ASAP7 Fmax is optimistic.
- Vivado, Quartus and ASAP7 power uses each tool's default switching activity,
  so compare power between configurations, not against other publications.
- The SKY130 power uses simulated activity, at the typical corner.
- ASAP7 is a predictive academic 7 nm library, not a foundry process.
- All configurations use 256 x 256 frames, so each stage holds two 256-pixel
  lines. The line buffers are the same in the binary and SC designs and take a
  large share of the area; the breakdown separates them.
