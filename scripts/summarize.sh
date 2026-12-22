#!/bin/bash

V=${1:?usage: bash summarize.sh <version folder> [run folder name]}
PER=${PER:-4}
if [ -n "$2" ]; then
  RUN="$V/config/runs/$2"
else
  RUN="$V/config/runs/$(ls -t "$V/config/runs" | head -1)"
fi
STAT="$RUN/06-yosys-synthesis/reports/stat.rpt"
S="$RUN/12-openroad-staprepnr"
TT="$S/nom_tt_025C_1v80"
OUT="$V/reports/q2_summary.txt"
mkdir -p "$V/reports"

{
echo "Run folder: $RUN"
echo "Clock period used for f_max: $PER ns"
echo

echo "=== 1. CELL COUNTS ==="
TOTAL=$(grep -m1 "Number of cells:" "$STAT" | awk '{print $NF}')
SEQ=$(awk '$1 ~ /^sky130_fd_sc_hd__(df|dl|sdf|edf)/ {s+=$2} END{print s+0}' "$STAT")
echo "Total cells:         $TOTAL"
echo "Sequential cells:    $SEQ"
echo "Combinational cells: $((TOTAL - SEQ))"
echo "XOR/XNOR cells:      $(awk '$1 ~ /__(xor|xnor)/ {s+=$2} END{print s+0}' "$STAT")"
echo

echo "=== 2. AREA (um^2) ==="
AREA=$(grep -m1 "Chip area" "$STAT" | awk '{print $NF}')
SEQA=$(grep -m1 "sequential elements" "$STAT" | awk '{print $(NF-1)}')
echo "Total area:          $AREA"
echo "Sequential area:     $SEQA"
awk -v a="$AREA" -v s="$SEQA" 'BEGIN{printf "Combinational area:  %.1f\n", a-s}'
echo

echo "=== 3. SETUP SLACK AND MAX FREQUENCY (Tmin = period - worst slack) ==="
for d in "$S"/nom_*; do
  c=$(basename "$d")
  ws=$(grep -E "^nom" "$d/ws.max.rpt" | awk '{print $2}')
  awk -v c="$c" -v ws="$ws" -v per="$PER" 'BEGIN{p=per-ws; printf "%-18s worst slack=%8.3f ns  Tmin=%7.3f ns  fmax=%7.1f MHz\n", c, ws, p, 1000/p}'
done
echo
echo "Summary table rows (columns: corner | hold worst | hold reg-reg paths | hold TNS |"
echo " hold violations | of which reg-reg | setup worst | setup reg-reg worst | setup TNS |"
echo " setup violations | of which reg-reg | max cap violations | max slew violations):"
grep "│" "$S/summary.rpt" | sed 's/│/ /g' | awk '{$1=$1; print}'
echo

echo "=== 4. WORST SETUP PATH IN EACH CORNER ==="
for d in "$S"/nom_*; do
  echo "-- $(basename "$d")"
  awk '/^Startpoint/{n++} n==1' "$d/max.rpt" | grep -E "^(Startpoint|Endpoint)|slack \("
done
echo

echo "=== 5. CRITICAL PATH DETAILS (tt) ==="
P=$(mktemp)
awk '/^Startpoint/{n++} n==1' "$TT/max.rpt" > "$P"
grep -E "^(Startpoint|Endpoint)" "$P"
grep -E "data arrival time|clock uncertainty|library setup time|data required time|slack \(" "$P" | awk '!seen[$0]++'
echo -n "Logic levels (gates between the start and end): "
awk '/data arrival time/{exit} NF==8 && $8 ~ /^\(sky130/ && $8 !~ /__(df|dl|sdf|edf)/ {c++} END{print c+0}' "$P"
echo -n "Clock-to-Q of the launching flop (ns): "
awk '/data arrival time/{exit} NF==8 && $8 ~ /^\(sky130/ && $7 ~ /\/Q$/ {print $4; f=1; exit} END{if(!f) print "n/a (path starts at an input port)"}' "$P"
echo "5 slowest cells on the path (delay ns, pin, cell):"
awk '/data arrival time/{exit} NF==8 && $8 ~ /^\(sky130/ && $8 !~ /__(df|dl|sdf|edf)/ {print $4, $7, $8}' "$P" | sort -rn | head -5
rm -f "$P"
echo

echo "=== 6. POWER (tt, mW; leakage in nW) ==="
awk '/^(Sequential|Combinational|Clock|Macro|Pad|Total)/ {printf "%-14s internal=%.4f  switching=%.4f  leakage=%.2f nW  total=%.4f mW\n", $1, $2*1e3, $3*1e3, $4*1e9, $5*1e3}' "$TT/power.rpt"
echo

echo "=== 7. HOLD SLACK (pre-CTS, for reference) ==="
for d in "$S"/nom_*; do
  echo -n "$(basename "$d") worst hold slack: "
  grep -E "^nom" "$d/ws.min.rpt" | awk '{print $2}'
done
echo

echo "=== 8. CLOCK AND SDC SETTINGS ==="
grep -E "clock clk|clock uncertainty" "$TT/max.rpt" | sort -u
for f in $(find "$RUN" -name "*.sdc" | head -3); do
  echo "-- $f"
  grep -E "create_clock|set_clock_uncertainty|set_input_delay|set_output_delay" "$f"
done
} 2>&1 | tee "$OUT"
