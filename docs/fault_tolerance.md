# Error, fault tolerance and the design space

The 2023 thesis treated SC error as noise to remove: longer streams, more lanes, more area and power. This note turns the question around. Given an error budget ε and a fault rate f, how much can the stochastic design be pruned (shorter streams, fewer bits, fewer lanes), and where in that space does it beat the binary design?

Scripts: [`scripts/faults.py`](../scripts/faults.py) (fault injection in the bit-exact model) and [`scripts/dse.py`](../scripts/dse.py) (cost model and win map). Data: [`results/value_error.csv`](../results/value_error.csv), [`results/faults.csv`](../results/faults.csv), [`results/dse_points.csv`](../results/dse_points.csv), [`results/dse_win.csv`](../results/dse_win.csv).

## 1. Error metrics used in the literature

| Level | Metric | Definition | Used by |
|---|---|---|---|
| One SC value | absolute error, MSE | e = p̂ − p, with p̂ = (ones in the stream) / T | Alaghi & Hayes, ACM TECS 2013; Qian et al., IEEE TC 2011 |
| Approximate arithmetic | ER, MED, NMED, MRED | error rate P(ŷ ≠ y); mean error distance E\|ŷ − y\|; NMED = MED / max output; mean relative error distance | Liang, Han & Lombardi, IEEE TC 2013 |
| Image | PSNR, SSIM | against the exact or binary output | most SC image papers |
| Edge map | precision, recall, F1; ODS/OIS on BSDS500; Pratt's FOM | against ground truth or a reference detector | Arbeláez et al., TPAMI 2011; Abdou & Pratt, Proc. IEEE 1979 |
| Fault tolerance | output error as a function of the injected bit-flip rate f | every bit flips independently with probability f (transient, symmetric) | Qian et al. 2011; Alaghi, Qian & Hayes, IEEE TCAD 2018 |

Here the value-level budget is the RMS error as a fraction of full scale, and the application-level budget is the edge error 1 − F1 against the fault-free 8-bit binary design.

## 2. One value: closed forms

Notation: pixel x ∈ {0, …, 255}, p = x/256. SC: stream length T, q = c/T, where c is the fault-free count of ones. Binary: an n-bit register holding ⌊x / 2^(8−n)⌋. Every bit flips independently with probability f.

**SC.** With faults, the count is c′ = c − B₁ + B₀, where B₁ ~ Bin(c, f) and B₀ ~ Bin(T − c, f). So E[c′/T] = q + f(1 − 2q) and Var[c′/T] = f(1 − f)/T, which gives

&nbsp;&nbsp;&nbsp;&nbsp;MSE_SC(x) = (q − p + f(1 − 2q))² + f(1 − f)/T.

- **Deterministic thresholds** (van der Corput, this design's RNG 1 and 3): q = ⌈xT/256⌉/T exactly.
- **Independent random thresholds:** the first term becomes p(1 − p)(1 − 2f)²/T + f²(1 − 2p)².

**Binary.** A flip of bit i changes the value by ±2^(i−n). To first order in f:

&nbsp;&nbsp;&nbsp;&nbsp;MSE_bin(x) = e_q(x)² + f · Σᵢ 4^(i−n) + O(f²) = e_q² + (f/3)(1 − 4^(−n)) + O(f²).

`faults.py` uses the exact second-order form, and it matches Monte Carlo to within 1% (figure below).

**Averaged over uniform pixels,** with T = 2^n so that both designs have the same resolution:

&nbsp;&nbsp;&nbsp;&nbsp;MSE_SC ≈ 1/(3T²) + f/T + f²/3
&nbsp;&nbsp;&nbsp;&nbsp;MSE_bin ≈ 1/(3·4ⁿ) + f/3

The quantization terms are equal. The fault terms are not:
- In binary, a flip costs on average a third of full scale squared, whatever n is.
- In SC, a flip costs 1/T, because every bit has weight 1/T. The only part that does not shrink with T is the bias f²/3.

![One value under bit flips](img/value_error.png)

## 3. The tolerance equation: how far can each design be pruned?

A design meets the budget ε when its RMS error is at most ε:

&nbsp;&nbsp;&nbsp;&nbsp;SC: 1/(3T²) + f/T + f²/3 ≤ ε²
&nbsp;&nbsp;&nbsp;&nbsp;binary: 1/(3·4ⁿ) + f/3 ≤ ε²
&nbsp;&nbsp;&nbsp;&nbsp;binary + TMR: the same, with f replaced by 3f² − 2f³ (fault-free voter)

**Shortest stream.** Solve for u = 1/T, then round T up to a power of two:

&nbsp;&nbsp;&nbsp;&nbsp;T*(ε, f) = 2^⌈log₂(1/u*)⌉, where u* = (3/2)(−f + √(5f²/9 + 4ε²/3))

**Fewest bits:**

&nbsp;&nbsp;&nbsp;&nbsp;n*(ε, f) = ⌈½ log₂(1 / (3ε² − f))⌉

**Fault ceilings.** These are the rates above which no T or n meets ε:

&nbsp;&nbsp;&nbsp;&nbsp;SC: f < √3 · ε    binary: f < 3ε²    binary + TMR: f < ε (approximately)

| ε (RMS) | SC ceiling | binary ceiling | binary + TMR ceiling |
|---|---|---|---|
| 0.01% | 1.7 × 10⁻⁴ | 3 × 10⁻⁸ | 10⁻⁴ |
| 0.1% | 1.7 × 10⁻³ | 3 × 10⁻⁶ | 10⁻³ |
| 1% | 1.7 × 10⁻² | 3 × 10⁻⁴ | 10⁻² |
| 10% | 0.17 | 0.03 | 0.1 |

**Pruning.** The fraction of the stream that can be removed, relative to the 2023 operating point T₀ = 256, is 1 − T*(ε, f)/T₀. For binary, n* tells how many bits of the 8 can go. Without faults (f = 0):
- T* = 2^⌈log₂(1/(√3 ε))⌉, so ε = 1% needs T = 64 and ε = 0.1% needs T = 1024.
- The binary design needs n* = log₂ T* bits for the same budget.

The two designs have the same precision cost, but SC pays it in clock cycles (K = T/P) or in lanes (P).

![Fault ceilings and minimum precision](img/dse_ceiling.png)

## 4. The pipeline: measured tolerance

The pipeline is non-linear (median, thresholded Sobel), so the value-level equations set the trends but not the edge error. `faults.py` injects flips into the bit-exact model:
- **SC:** each of the nine input stream bits on every clock, and each output stream bit.
- **Binary:** every bit of the nine window pixels and of the output.

In both designs the line buffers are assumed fault-free, since they hold binary pixels either way.

E_pipe(d, f) = 1 − F1(edges of design d at fault rate f, fault-free 8-bit binary edges)

![Edge error under bit flips](img/faults.png)

### Debiased counters

The bias term f(1 − 2q) in section 2 is known once f is known, so the counter at the end of each stage can remove it:

&nbsp;&nbsp;&nbsp;&nbsp;q̂ = (c′/T − f_e) / (1 − 2 f_e), clipped to [0, 1]

Here f_e is the flip rate of that stage's output stream: f for the median (the majority votes most input flips away), 2f(1 − f) for the Gaussian MUX, and an odd number of flips over the XOR and its output for the Sobel. The correction costs one subtract and one constant multiply per pixel, at counter rate. It moves the SC floor from f/√3 down to the variance term f/T, so long streams keep paying off under faults. At f = 1% and T = 256 the edge error falls from 29% to about 5% (middle panel above). Short streams gain little, because their quantization error dominates.

## 5. The design space

**Designs.**
- SC: d = (T, P, R, debias) with T ∈ {16, …, 256}, P | T, R ∈ {LFSR, deterministic}.
- Binary: d = (n, protection) with n ∈ {4, …, 8} and protection ∈ {none, TMR on the datapath}.

**Target.** Costs come from Vivado 2025.2 place and route on a Zynq UltraScale+ (xczu7ev-2) with a 2.5 ns clock constraint. The two row memories of each line buffer map to block RAM (`ram_style = "block"`), so the line-buffer cost is a fixed number of BRAM tiles. The cost of a design is then its LUTs and its energy per pixel. ASAP7 has no memory cells, so the ASIC version had to build its line buffers from flip-flops. On the FPGA, BRAM holds the rows and is clock-enabled only when a pixel shifts in, which gives the clock gating the ASIC version lacked. The main README has an ASIC version with SRAM macros on SKY130 ([layout at 250 MHz](../README.md#sky130-layout-at-250-mhz)).

**Energy per pixel.** E = P_dyn · K · t_clk. P_dyn is the vectorless dynamic power with the input valid held at 1/K duty and the pixel data toggling once per pixel. Device static power is left out, since it belongs to the whole FPGA.

**Feasible set.** F(ε, f) = { d : E_pipe(d, f) ≤ ε and F_max / K ≥ R_min }, with R_min ∈ {0, 50 Mpx/s}.

**Win region.** W = { (ε, f) : min over d_SC in F of C(d_SC) < min over d_bin in F of C(d_bin) }, for C = LUTs and C = energy per pixel.

`dse.py` evaluates W only on the placed-and-routed design points, so no cost is extrapolated. Binary + TMR is the one modelled point: datapath LUTs and energy tripled, one voter LUT per output bit, line buffers shared.

![Win map](img/dse_win.png)

## 6. Results: where SC wins on the FPGA

On this FPGA, binary is cheaper in 248 of the 252 cells of the map. SC wins in only four, all on LUTs: a 10% edge error at f = 10⁻³, and a 20% edge error at f = 3·10⁻³. In those cells the binary design must be triplicated to survive the faults, while the deterministic SC design at T = 64 survives as it is. SC saves 34% of the LUTs with no rate floor (T = 64, P = 1), and 12% at 50 Mpx/s (T = 64, P = 8).

Placed and routed points (xczu7ev-2, 2.5 ns constraint, all with 3 BRAM tiles):

| Design | Edge error, f = 0 | LUTs | Energy per pixel (pJ) | Pixel rate (Mpx/s) |
|---|---|---|---|---|
| binary, n = 4 | 4.0% | 449 | 123 | 513 |
| binary, n = 6 | 1.1% | 584 | 155 | 492 |
| binary, n = 8 (reference) | 0% | 677 | 203 | 380 |
| SC deterministic, T = 64, P = 1 | 4.9% | 526 | 3,360 | 8 |
| SC deterministic, T = 64, P = 8 | 4.9% | 703 | 500 | 61 |
| SC deterministic, T = 16, P = 16 | 50.5% | 722 | 145 | 513 |
| SC deterministic, T = 256, P = 32 | 2.1% | 1,553 | 880 | 60 |
| SC LFSR, T = 256, P = 256 (2023 style) | 4.3% | 33,748 | 7,620 | 326 |

Why binary usually wins:

1. **Binary prunes as well as SC does.** Cutting n from 8 to 4 bits costs 4% edge error, the same as cutting T from 256 to 64 in SC. Both are the same precision cut: SC pays for it in cycles or lanes, and binary in wires.
2. **The line buffers are a fixed cost.** Each line buffer is 280–390 LUTs of padding and control logic plus its BRAM, the same in both designs. That is half to two thirds of every small design. The datapaths differ by only about 100–200 LUTs.
3. **Energy scales with clocks per pixel.** SC spends K = T/P clocks on each pixel. Even with BRAM clock-enabled per pixel, the counters, selects and output registers toggle every clock. The cheapest SC point (T = 16, P = 16, K = 1) uses 145 pJ, but its 50% edge error makes it useless.
4. **Faults are where SC pays off.** Plain binary loses about 13% edge error at f = 10⁻³, whatever n is; T = 64 SC loses 3.5%. Binary closes the gap with TMR, which costs roughly 1.8× its LUTs. That is the only part of the map SC wins.

Compared with the 2023 design (SC LFSR, T = P = 256), the deterministic T = 64, P = 8 design is 48× smaller and 15× more energy-efficient, for about the same edge error. Most of the saving comes from replacing the LFSR comparators with deterministic thresholds and from the shorter stream that the tolerance equation allows.

### What would move the boundary

- **A higher fault rate in the datapath only:** for example, near-threshold or overclocked logic with protected memories. SC's ceiling is √3·ε against 3ε² for binary.
- **Debiased counters** extend SC's region to f ≈ 10⁻² at ε = 5–10%. The current map already includes them, but at T = 256 their LUT cost still loses to binary + TMR.
- **Sharing the line buffers** across more than one filter chain, which removes the fixed cost from the comparison.

Limitations: the energy numbers come from Vivado's vectorless estimate with a stated input activity, not board measurements. Faults are injected only into the datapath, since the line buffers are binary in both designs. The TMR cost is modelled, not synthesized.
