# mac8: 8-bit MAC, RTL to GDSII (SKY130, OpenLane 2)

Final design: v1 two-stage pipeline + operand isolation, default synthesis strategy,
FP_CORE_UTIL = 65, top/bottom floorplan margins of one row height, hold-slack margins 0.

| Result | Value |
|---|---|
| Die / core / cell area | 9178.4 / 7607.3 / 5072.4 um^2 |
| Total power | 1.994 mW (flow value, ff corner); 1.710 mW at tt |
| tt setup / hold | +0.276 ns / +0.227 ns |
| DRC / LVS | 0 / match |
| Known limits | setup fails at ss (-3.1 ns); 2 max-fanout violations |

## History
Tags: baseline, v1, v3-isolation, v3-hold-margins, v3-margins, final.
Branches: experiment/v2-three-stage, experiment/isolation-util65, experiment/synth-strategy.
Each milestone's results are in results/<milestone>/. Full run folders are not in the repo.
Note: the util-60 run of v1 was run in a folder named v1_u70.
