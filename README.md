# mac8: 8-bit MAC, RTL to GDSII in SKY130 (OpenLane 2)

A synchronous 8-bit unsigned multiply-accumulate unit, `Y = Y + A*B`, taken from
RTL through synthesis, floorplan, placement, CTS, routing, signoff checks and GDSII
with the OpenLane 2 flow (Yosys, OpenROAD, OpenSTA, Magic, KLayout, Netgen) on the
SKY130 PDK. The repository history follows the design iterations, so each tag is one
step of the optimization story.

## Specification and targets

```verilog
module mac8 (input clk, input reset, input enable,
             input [7:0] A, input [7:0] B, output [19:0] Y);
```

- Synchronous, active-high reset. One result per clock cycle (throughput 1).
- 20-bit accumulator, so 4,100+ worst-case accumulations cannot overflow.

| Target | Requirement | Final design |
|---|---|---|
| Clock period | <= 4 ns (>= 250 MHz) | 4 ns; fmax about 268 MHz (tt) |
| Die area | <= 10,000 um^2 | 9,178.4 um^2 |
| Power | <= 2 mW (hard limit) | 1.994 mW (flow value) / 1.710 mW at tt |
| Setup / hold slack (tt) | >= 0 | +0.276 ns / +0.227 ns |
| DRC | 0 violations | 0 (Magic), 0 (KLayout) |
| LVS | pass | "Circuits match uniquely" |

## Final design

The delivered design is **v1 (two-stage pipeline) + operand isolation**:

1. **Stage 1:** the 8x8 product is registered (`prod_r`, 16 bit) together with a
   `valid_r` flag.
2. **Stage 2:** the product is added into the 20-bit accumulator `acc`.
3. **Operand isolation:** inputs are gated as `A_g = A & {8{enable}}` and
   `B_g = B & {8{enable}}`, so the multiplier does not toggle when `enable = 0`.

Flow settings that differ from the defaults (see `config/config.json`):

| Setting | Value | Why |
|---|---|---|
| `CLOCK_PERIOD` | 4 | target |
| `FP_CORE_UTIL` | 65 | fewer filler/repair cells, lower power |
| `TOP_MARGIN_MULT`, `BOTTOM_MARGIN_MULT` | 1 | die/core margin of one row (2.72 um) |
| `PL_RESIZER_HOLD_SLACK_MARGIN`, `GRT_RESIZER_HOLD_SLACK_MARGIN` | 0.0 | avoids over-inserting hold buffers |
| Synthesis strategy | default | AREA 2 / AREA 3 were worse |

### Final layout metrics (`results/final/`)

| Item | Value |
|---|---|
| Die / core / standard-cell area | 9,178.4 / 7,607.3 / 5,072.4 um^2 (98.645 x 93.045 um die) |
| Cells / flip-flops | 690 / 37 |
| Utilization | 66.7 % |
| Tap / fill cells | 102 / 479 |
| Power (flow `power__total`) | 1.994 mW (internal 1.239, switching 0.755, leakage 5.8 nW) |
| Power (`report_power`, nom_tt) | 1.710 mW (comb 50.7 %, seq 27.9 %, clock 21.3 %) |
| Clock | 6 buffers + 2 inverters, latency 0.340 to 0.344 ns, skew about 4 ps |
| Critical path | 3.699 ns (input to register), 3.391 ns (register to register) |
| Routing | wirelength 8,800, 3,717 vias, DRC iterations 116, 100, 83, 1, 0 |
| Antenna / power grid / IR drop | 0 / 0 / worst 1.9 mV |
| Repair buffers | 96 (35 setup, 10 hold) |

### Timing across corners

| Corner | Setup (ns) | Hold (ns) |
|---|---|---|
| nom_tt 25C 1.80V | +0.276 (max parasitics +0.241) | +0.227 |
| nom_ss 100C 1.60V | -3.075 (worst -3.122), 27 violating paths, TNS -46.6 | +0.714 |
| nom_ff -40C 1.95V | +1.521 | +0.042 (worst) |

## Repository layout

## Repository layout

```text
mac8-rtl2gds/
├── rtl/
│   └── mac8.v                   RTL of the checked-out milestone
├── tb/
│   └── mac8_tb.v                self-checking testbench
├── config/
│   └── config.json              OpenLane 2 configuration of the milestone
├── constraints/
│   ├── constraints.sdc          baseline SDC
│   └── mac8_final.sdc           final SDC (final commit)
├── layout/
│   └── mac8.gds                 final GDSII (final commit)
├── verification/                DRC and LVS reports (final commit)
├── results/
│   └── <milestone>/
│       ├── metrics.json             flow metrics (area, power, slack, DRC counts)
│       ├── config.resolved.json     exact configuration the flow used
│       ├── stat.rpt                 synthesis cell statistics
│       ├── cts.rpt                  clock tree report
│       ├── irdrop.rpt               IR-drop report
│       ├── sta/                     per-corner max, min, power, skew, clock reports
│       ├── verification/            Magic and KLayout DRC, Netgen LVS reports
│       ├── screenshots/             simulation and layout images, where available
│       └── sim_*.log                simulation logs, where available
└── scripts/
    ├── collect.sh               copies a run's reports into results/<milestone>/
    └── summarize.sh             prints a summary of a run
```

Full OpenLane run folders (several GB: `.odb`, `.spef`, `.sdf`, `.lib`) are not in the
repository (see `.gitignore`); only the reports needed to check each result are kept.

## Version history

Every milestone is a tag. Checking out a tag gives the RTL, config and results of
that step.

| Tag | Branch | Change | Result (flow power) |
|---|---|---|---|
| `baseline` | main | single-stage MAC, synthesis only | 3.370 mW (synthesis-stage) |
| `v1` | main | product register, two-stage pipeline | 2.554 mW (util 50), 2.648 mW (util 60) |
| `v2` | experiment/v2-three-stage | three-stage pipeline | 3.157 mW (util 50), rejected |
| `v3-isolation` | main | v1 + operand isolation (A and B) | 2.108 mW (util 60) |
| `v3-hold-margins` | main | hold-slack margins set to 0 | 2.082 mW |
| `v3-margins` | main | top/bottom margins of one row, util 60 | 2.152 mW |
| `final` | main | util 65 + all of the above | **1.994 mW** |

Notes on the table:

- v2 was branched off v1 and abandoned: the extra stage added registers, area and
  clock power and made post-route power worse. v3 therefore grows from v1.
- The "util 60" run of v1 was executed in a folder named `v1_u70`.
  Its configuration was util 60, so `results/v1-util60/` is that run.
- The power figures are the flow's `power__total`, which is the fast-corner (ff,
  1.95 V) value and so the highest of the three corners. Dynamic power scales
  with V^2, hence tt is about 14 % lower (1.710 mW for the final design).
  Power is a vectorless estimate (default switching activity), not VCD-annotated.

### Experiments that were tried and rejected

| Branch | Experiment | Outcome |
|---|---|---|
| `experiment/v2-three-stage` | extra pipeline stage | more area and power |
| `experiment/isolation-util65` | operand isolation at util 65, no margin changes | 2.059 mW, superseded by `final` |
| `experiment/synth-strategy` | Yosys `AREA 2` (2.245 mW) and `AREA 3` (2.184 mW) | worse than default synthesis |
| not in repo | removing `valid_r` / enable logic | 2.205 mW, worse |
| not in repo | isolating only operand A | 2.202 mW, hold violation of -0.0013 ns, 2 fanout violations |
| not in repo | adder types CS, FA, YOSYS | YOSYS (default) was best |

Runs for the experiments marked "not in repo" were not kept; they are documented in the
report only.
