#!/bin/sh
# Run the specification tests TEST-001..TEST-020 (tb_ospi.sv) with Icarus Verilog (in PATH).
# usage: sh run_req_tests.sh [-o <output dir>] [-j <parallel runs>] [-s <seed offset>] [-r <rtl dir>]
#                            [-m <mode>] [-a <target>] [-x <old rtl>] [-k 1] [-c "<configurations>"] [-t "<tests>"]
#   -m  PARA_SPI_MODE of the DUT: 2 OSPI (default), 1 QSPI, 0 SPI; one mode per call
#   -a  PARA_ASIL_TARGET of the DUT: 0 none (default), 1 ASIL B set, 2 ASIL D set
#   -x  folder with the RTL of version 1.0: it runs beside the DUT and all outputs are compared in every
#       cycle (needs -a 0)
#   -s  added to the seed of every run, so another offset gives another random regression
#   -r  take the m_ospi*.sv files from this folder (an RTL copy, for example a mutant)
#   -k  1: keep the logs of a finished run and only build its summary again
#   -c  subset of: def wide max min noxip          -t  subset of: 1 2 ... 21 23 ... 32
# TEST-017..019 need the OSPI build and TEST-007 the multi-lane formats, so the other modes skip them.
# Output (default verification/sim/req_m<mode>): <out>/summary.log (date, tool, commit, seeds, one line per run, merged coverage) and one
# log per run. Exit status 0 only when every run passed and no coverage bin is empty (the bin check
# needs the full set, so it is skipped with -c or -t).
HERE=$(cd "$(dirname "$0")" && pwd); RTL=$HERE/../../rtl; RTL_ARG=; OUT=; MODE=2; ASIL=0; OLD=; JOBS=8; OFS=0
CFGS="def wide max min noxip"; TESTS="1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 23 24 25 26 27 28 29 30 31 32"; FULL=1; KEEP=0
while [ $# -gt 0 ]; do case "$1" in
  -o) OUT=$2 ;; -j) JOBS=$2 ;; -s) OFS=$2 ;; -m) MODE=$2 ;; -r) RTL_ARG=$2 ;; -k) KEEP=$2 ;;
  -a) ASIL=$2 ;; -x) OLD=$2 ;; -c) CFGS=$2; FULL=0 ;; -t) TESTS=$2; FULL=0 ;; *) echo "unknown argument $1"; exit 2 ;; esac; shift 2; done
case $MODE in 0|1|2) ;; *) echo "-m takes 0, 1 or 2"; exit 2 ;; esac
S=; [ "$ASIL" = 0 ] || S=_a$ASIL; [ -n "$OLD" ] && S=_miter
: "${OUT:=$HERE/../sim/req_m$MODE$S}"
mkdir -p "$OUT" || exit 2; OUT=$(cd "$OUT" && pwd)
[ $KEEP = 1 ] || rm -f "$OUT"/*.t*.log "$OUT"/*.vvp "$OUT"/jobs
FILES=$(tr -d '\r' < "$RTL/filelist.f" | grep '\.sv' | while read -r f; do
  b=$(basename "$f"); if [ -n "$RTL_ARG" ] && [ -f "$RTL_ARG/$b" ]; then echo "$RTL_ARG/$b"; else echo "$RTL/$f"; fi; done)

# An RTL copy without PARA_ASIL_TARGET is version 1.0: no safety ports.
DEF="-Ptb_ospi.ASIL=$ASIL"; [ "$ASIL" = 0 ] || DEF="$DEF -DSAFE"; [ "$ASIL" = 2 ] && DEF="$DEF -DSAFE_D"; [ $MODE = 2 ] && DEF="$DEF -DMODE_OSPI"
grep -q PARA_ASIL_TARGET "${RTL_ARG:-$RTL}/m_ospi.sv" || DEF="-DNO_ASIL"
if [ -n "$OLD" ]; then                       # the modules of version 1.0 get the prefix o10_
  mkdir -p "$OUT/old"; rm -f "$OUT"/old/*.sv
  for f in "$OLD"/m_ospi*.sv "$OLD"/csr/*.sv; do sed 's/\bm_ospi/o10_m_ospi/g; s/\bm_vlsit_csr_/o10_m_vlsit_csr_/g' "$f" > "$OUT/old/o10_$(basename "$f")"; done
  DEF="$DEF -DMITER -DVLSIT_SYNTHESIS"; FILES="$FILES $(ls "$OUT"/old/*.sv)"
fi

if [ $KEEP = 0 ]; then
# Configuration: elaboration parameters | clock set | seed | LIGHT (1 = random quarter of the matrices)
config() { case $1 in
  def)   echo "|0|1|0" ;;
  wide)  echo "-Ptb_ospi.AW=40 -Ptb_ospi.DW=64 -Ptb_ospi.IDW=4 -Ptb_ospi.NCS=4 -Ptb_ospi.DEPTH=4|1|2|1" ;;
  max)   echo "-Ptb_ospi.AW=64 -Ptb_ospi.DW=128 -Ptb_ospi.IDW=16 -Ptb_ospi.NCS=16 -Ptb_ospi.DEPTH=64|2|3|1" ;;
  min)   echo "-Ptb_ospi.MAXB=1 -Ptb_ospi.DEPTH=2|3|4|1" ;;
  noxip) echo "-Ptb_ospi.XSIZE=0|0|5|1" ;; esac; }
for c in $CFGS; do
  P=$(config $c | cut -d'|' -f1)
  iverilog -g2012 $DEF -I "$HERE/../env" -I "$HERE/../models" -I "$HERE" -Ptb_ospi.SPIM=$MODE $P -s tb_ospi -o "$OUT/$c.vvp" "$HERE/tb_ospi.sv" "$HERE"/../env/*.sv "$HERE"/../models/*.sv $FILES \
    > "$OUT/$c.compile.log" 2>&1 || { echo "COMPILE FAIL $c"; head -5 "$OUT/$c.compile.log"; exit 1; } &
done; wait
for c in $CFGS; do [ -f "$OUT/$c.vvp" ] || exit 1; done
# Tests 1, 5 and 6 run as four parts, one per SPI mode, and test 24 as four parts of its cases. Tests of the XIP window need XIP.
for t in $TESTS; do for c in $CFGS; do
  [ $c = noxip ] && case $t in 1|3|4|11|15|19|2[3-9]|3?) continue ;; esac
  [ $MODE != 2 ] && case $t in 17|18|19) continue ;; esac
  [ $MODE = 0 ] && [ $t = 7 ] && continue
  # TEST-023..032 need safety mechanisms, TEST-030 and TEST-032 those of the ASIL D set.
  [ "$ASIL" = 0 ] && [ $t -gt 21 ] && continue
  [ "$ASIL" != 2 ] && case $t in 30|32) continue ;; esac
  config $c | { IFS='|' read -r p k s l; s=$((s + OFS))
    case $t in 1|5|6|24) for q in 0 1 2 3; do echo "$c $t $k $s $l $q"; done ;; *) echo "$c $t $k $s $l -1" ;; esac; }
done; done > "$OUT/jobs"
export OUT
xargs -P "$JOBS" -L 1 sh -c 'L="$OUT/$0.t$1.p$5.log"; timeout ${SIM_TIMEOUT:-3600} vvp -n "$OUT/$0.vvp" +TEST=$1 +CLK=$2 +SEED=$3 +LIGHT=$4 +PART=$5 > "$L" 2>&1 || echo "RUN ENDED WITH STATUS $?" >> "$L"' < "$OUT/jobs"
fi

S=$OUT/summary.log; cd "$HERE"
{ echo "Specification test regression of m_ospi, PARA_SPI_MODE $MODE, PARA_ASIL_TARGET $ASIL${OLD:+, compared with version 1.0}"
  echo "date      $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "tool      $(iverilog -V 2>/dev/null | head -1)"
  echo "commit    $(git rev-parse HEAD)"
  D=$(git status --porcelain -- ../../rtl | tr '\n' ' '); [ -n "$D" ] && D="MODIFIED: $D" || D="unchanged from the commit"
  echo "rtl       ${RTL_ARG:-rtl/, $D}"
  echo "bench     sha256 $(cat tb_ospi.sv tb_ospi_safety.svh ../env/*.sv ../models/*.sv ../env/*.svh ../models/*.svh | tr -d '\r' | sha256sum | cut -c1-16) (tb_ospi.sv, verification/env and verification/models)"
  echo "seed      offset $OFS; the seed of every run is in its line"
  echo; echo "configuration test part seed clock-set result"
} > "$S"
while read -r c t k s l q; do
  L=$OUT/$c.t$t.p$q.log; R=$(grep '^RESULT' "$L" | cut -d' ' -f3-); [ -n "$R" ] || R="FAIL no result: $(tail -1 "$L" | cut -c1-80)"
  [ $q = -1 ] && q=all
  printf '%-6s TEST-%03d %-4s seed %-3s clk %s  %s\n' $c $t $q $s $k "$R"
  case "$R" in FAIL*) grep 'CHECK FAIL\|SVA-\|TIMEOUT' "$L" | sed 's/^ *CHECK FAIL [0-9]*: //; s/ = .*//; s/ at [0-9]*//' | sort | uniq -c | sort -rn | head -5 | sed 's/^/         /' ;; esac
done < "$OUT/jobs" >> "$S"
echo >> "$S"
cat "$OUT"/*.t*.log | awk '/^COV /{c=$NF; b=$0; sub(/^COV /,"",b); sub(/ [0-9]+$/,"",b); gsub(/ /,"",b); n[b]+=c; split(b,f,":"); grp[b]=f[1]}
  END{for(b in n){t[grp[b]]++; if(n[b]) h[grp[b]]++; else z[b]}
      for(g in t) printf "coverage %-10s %d of %d bins hit\n", g, h[g], t[g] | "sort"; close("sort")
      for(b in z){print "coverage EMPTY BIN " b | "sort"; e++} close("sort"); printf "coverage empty bins %d\n", e}' >> "$S"
NR=$(wc -l < "$OUT/jobs"); NF=$(grep -c '^[a-z]* *TEST-[0-9]* .*FAIL' "$S"); NE=$(sed -n 's/^coverage empty bins //p' "$S")
NV=$(cat "$OUT"/*.t*.log | awk '/^SVA /{a+=$3;b+=$5;c+=$7;r+=$9;p+=$13;m+=$15} END{printf "SVA-001 %d, APB protocol %d, SVA-002/003 %d violations over %d AXI read beats, %d APB transfers, %d SPI commands",a,b,c,r,p,m}')
{ echo "checkers  $NV"; [ $FULL = 1 ] || NE=0
  [ "$NF" = 0 ] && [ "$NE" = 0 ] && V=PASS || V=FAIL; echo "TOTAL $V: $NR runs, $NF failed, $NE empty coverage bins"; } >> "$S"
cat "$S"; tail -1 "$S" | grep -q 'TOTAL PASS'
