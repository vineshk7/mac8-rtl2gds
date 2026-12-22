#!/usr/bin/env bash
# usage: scripts/collect.sh <milestone> "<run folder>"
set -u
M="$1"; RUN="$2"; DST="results/$M"
mkdir -p "$DST/sta" "$DST/verification"
last() { local f; for f in "$@"; do [ -e "$f" ] && echo "$f"; done | sort -V | tail -1; }
grab() { local f; f="$(last "${@:2}")"; [ -n "$f" ] && cp -f "$f" "$1"; }
grab "$DST/"                     "$RUN"/final/metrics.json
grab "$DST/config.resolved.json" "$RUN"/resolved.json
grab "$DST/sta/"                 "$RUN"/*-openroad-stapostpnr/summary.rpt
for c in nom_tt_025C_1v80 nom_ss_100C_1v60 nom_ff_n40C_1v95; do
  mkdir -p "$DST/sta/$c"
  for f in max.rpt min.rpt power.rpt skew.max.rpt skew.min.rpt clock.rpt; do
    grab "$DST/sta/$c/" "$RUN"/*-openroad-stapostpnr/$c/$f
  done
done
grab "$DST/"              "$RUN"/*-yosys-synthesis/reports/stat.rpt
grab "$DST/"              "$RUN"/*-openroad-cts/cts.rpt
grab "$DST/"              "$RUN"/*-openroad-irdropreport/irdrop.rpt
grab "$DST/verification/" "$RUN"/*-magic-drc/reports/drc_violations.magic.rpt
grab "$DST/verification/" "$RUN"/*-klayout-drc/reports/drc_violations.klayout.json
grab "$DST/verification/" "$RUN"/*-netgen-lvs/reports/lvs.netgen.rpt
echo "collected into $DST"
