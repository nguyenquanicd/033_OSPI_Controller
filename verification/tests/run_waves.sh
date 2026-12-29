#!/bin/sh
# Waveforms of the ten tests with the highest risk (iverilog and vvp in PATH).
# usage: sh run_waves.sh [-o <output dir>] [-j <jobs>] [test ...]; default output ../waves
# Each test runs twice with the seed of configuration def: the first run finds the event, the second dumps
# a window around it. Times are in ps. The window table is written to <output dir>/windows.txt.
HERE=$(cd "$(dirname "$0")" && pwd); OUT=$HERE/../waves; J=3; T=
while [ $# -gt 0 ]; do case "$1" in -o) OUT=$2; shift 2 ;; -j) J=$2; shift 2 ;; *) T="$T $1"; shift ;; esac; done
[ -n "$T" ] || T="1 3 8 11 18 19 20 23 25 29"
RTL=$HERE/../../rtl; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd); B=$OUT/build; mkdir -p "$B"
FILES=$(tr -d '\r' < "$RTL/filelist.f" | grep '\.sv' | sed "s|^|$RTL/|")
for a in 0 2; do
  D="-Ptb_ospi.ASIL=$a -DMODE_OSPI"; [ $a = 2 ] && D="$D -DSAFE -DSAFE_D"
  iverilog -g2012 $D -I "$HERE/../env" -I "$HERE/../models" -I "$HERE" -Ptb_ospi.SPIM=2 -s tb_ospi -s wave_dump -o "$B/a$a.vvp" \
    "$HERE/tb_ospi.sv" "$HERE/wave_dump.sv" "$HERE"/../env/*.sv "$HERE"/../models/*.sv $FILES > "$B/a$a.log" 2>&1 || { echo "COMPILE FAIL"; head -5 "$B/a$a.log"; exit 1; } &
done; wait
export OUT B
cat > "$B/one.sh" <<'X'
t=$1; n=$(printf 'TEST-%03d' $t); p=-1; [ $t = 1 ] && p=0; a=0; [ $t -gt 22 ] && a=2
case $t in 1) L=3000000; H=3000000 ;; 3) L=12000000; H=3000000 ;; 8) L=2000000; H=4000000 ;; 11) L=1000000; H=6000000 ;; 18) L=2000000; H=3000000 ;;
  19) L=2000000; H=4000000 ;; 20) L=500000; H=8000000 ;; 23) L=3000000; H=2000000 ;; 25) L=500000; H=3000000 ;; *) L=300000; H=1000000 ;; esac
R="vvp -n $B/a$a.vvp +TEST=$t +CLK=0 +SEED=1 +LIGHT=0 +PART=$p"
E=$($R +WFIND | sed -n 's/^EVENT //p' | tr -d '\r'); [ -n "$E" ] || { echo "$n no event"; exit 0; }
S=$((E > L ? E - L : 1000)); Z=$((E + H)); (cd "$B" && $R +WS=$S +WE=$Z +WF=$n.vcd > $n.log 2>&1)
grep -q DUMPED "$B/$n.log" || { echo "$n no dump"; exit 0; }
grep -v '^\$date' "$B/$n.vcd" | gzip -9n > "$OUT/$n.vcd.gz"; echo "$n target $a seed 1 part $p window $S to $Z event $E fails $(grep -c 'CHECK FAIL' "$B/$n.log")"
X
echo "$T" | tr ' ' '\n' | grep . | xargs -P "$J" -n 1 sh "$B/one.sh" | sort > "$OUT/windows.txt"; cat "$OUT/windows.txt"
