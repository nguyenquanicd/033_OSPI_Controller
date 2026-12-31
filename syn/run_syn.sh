#!/bin/sh
# Map m_ospi to a standard-cell library and check delay and logic depth (BUG-038..BUG-041).
# usage: sh run_syn.sh <def|xip|max> <output dir> [-m <mode>] [-a <target>] [-r <rtl dir>]
#   def  default parameters
#   xip  XIP window of 16 MiB
#   max  XIP window, AXI 64-bit address / 128-bit data / 16-bit ID, 16 CS, FIFO depth 64
#   -m   PARA_SPI_MODE: 2 OSPI (default), 1 QSPI, 0 SPI
#   -a   PARA_ASIL_TARGET: 0 none (default), 1 ASIL B set, 2 ASIL D set
#   -r   take the RTL from <rtl dir> (default ../rtl), for example an older copy
# Environment: OSPI_LIB     Liberty file (default: gscl45nm.lib of 023_USB20_Controller, read only)
#              OSPI_PERIOD  clock period limit in ps (default 1667, 600 MHz)
#              OSPI_MAP_PERIOD  delay target of the mapping in ps (default 1200). It is below the
#                           limit, because the mapper trades spare delay for more cells on a path
#              OSPI_STAGES  largest number of cells on a path (default 17)
#              PYTHON       Python 3 (default python)
# Needs yosys with the slang plugin in PATH. The result is a pre-layout estimate: cell delays from
# Liberty with pin loads, no wire load, no clock tree, no process corners.
# Exit: 0 pass, 1 over a limit, 2 the flow could not run.
HERE=$(cd "$(dirname "$0")" && pwd); WS=$HERE/../..; RTL=$HERE/../rtl
CFG=$1; OUT=$2; MODE=2; ASIL=; shift 2
while [ $# -gt 0 ]; do case "$1" in -r) RTL=$2; shift 2 ;; -m) MODE=$2; shift 2 ;; -a) ASIL=$2; shift 2 ;; *) echo "unknown option $1"; exit 2 ;; esac; done
if command -v cygpath > /dev/null 2>&1; then
  mkdir -p "$OUT"; OUT=$(cygpath -m "$OUT"); WS=$(cygpath -m "$WS"); RTL=$(cygpath -m "$RTL"); HERE=$(cygpath -m "$HERE")
fi
LIB=${OSPI_LIB:-$WS/023_USB20_Controller/syn/pdk_freepdk45/gscl45nm.lib}
XIP="-G PARA_XIP_SIZE_BYTES=32'h01000000"
case "$CFG" in
  def) GP="" ;;
  xip) GP="$XIP" ;;
  max) GP="$XIP -G PARA_AXI_ADDR_W=64 -G PARA_AXI_DATA_W=128 -G PARA_AXI_ID_W=16 -G PARA_NUM_CS=16 -G PARA_FIFO_DEPTH=64" ;;
  *) echo "unknown configuration $CFG"; exit 2 ;;
esac
command -v yosys > /dev/null 2>&1 || { echo "yosys not found in PATH"; exit 2; }
[ -f "$LIB" ] || { echo "Liberty file not found: $LIB"; exit 2; }
mkdir -p "$OUT/tmp"; rm -f "$OUT/net.json"
# The delivered filelist is the only source list; ../../ in it is the repository root.
FILES=$(tr -d '\r' < "$RTL/filelist.f" | sed '/^ *#/d;/^ *\/\//d;/\.sv/!d' | sed "s|^\.\./\.\./|$WS/|;t;s|^|$RTL/|")
# The second capture works from the same inputs as the first one. Keep its flops, or the merge of equal
# cells removes them together with the check (SM-13); a product flow needs the same constraint.
KEEP=; case "$ASIL" in 1|2) KEEP="proc
flatten
setattr -set keep 1 c:*u_capture_dup* c:*u_ctrl_event_sync_dup* c:*u_ptr_chk* %u %u t:*dff* %i
"; esac
cat > "$OUT/syn.ys" <<Y
plugin -i slang
read_slang --top m_ospi -G PARA_SPI_MODE=$MODE ${ASIL:+-G PARA_ASIL_TARGET=$ASIL} $GP -D VLSIT_SYNTHESIS --keep-hierarchy $(echo $FILES)
hierarchy -check -top m_ospi
${KEEP}synth -flatten -top m_ospi -run begin:check
opt -full
dfflibmap -liberty $LIB
abc -liberty $LIB -D ${OSPI_MAP_PERIOD:-1200} -script "+strash;&get,-n;&fraig,-x;&put;scorr;dc2;strash;if,-g,-K,6;strash;if,-g,-K,6;strash;dch;&get,-n;&nf,{D};&put;buffer,-p,-c,-N,12;upsize,{D};dnsize,{D};stime,-p"
opt_clean -purge
stat -liberty $LIB
write_json $OUT/net.json
Y
# Each run has its own temporary folder, so parallel runs do not touch each other's ABC files.
T=$OUT/tmp; command -v cygpath > /dev/null 2>&1 && T=$(cygpath -w "$T")
TMP=$T TEMP=$T TMPDIR=$OUT/tmp yosys -Q -l "$OUT/syn.log" "$OUT/syn.ys" > /dev/null 2>&1
[ -f "$OUT/net.json" ] || { echo "synthesis failed: $(grep -m1 ERROR "$OUT/syn.log")"; exit 2; }
"${PYTHON:-python}" "$HERE/sta.py" "$OUT/net.json" "$LIB" "${OSPI_PERIOD:-1667}" "${OSPI_STAGES:-17}" -top 5 -v > "$OUT/sta.txt" 2>&1
grep "^RESULT" "$OUT/sta.txt" || { tail -2 "$OUT/sta.txt"; exit 2; }
grep -q "^RESULT: PASS" "$OUT/sta.txt"
