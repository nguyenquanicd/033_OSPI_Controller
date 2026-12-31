#!/bin/sh
# Run the BUG-001..BUG-052 testcases with Icarus Verilog (iverilog/vvp in PATH).
# usage: sh run_bug_tests.sh [TC ...] [-o <output dir>] [-r <rtl dir> -old]
#   default: all testcases on ../../rtl, output ../sim/bug_m<mode>. The BUG numbers are those of the
#   bug report of 017_QSPI_Controller, from which this IP and these testcases are derived.
#   -m <mode> PARA_SPI_MODE of the DUT: 2 OSPI (default), 1 QSPI, 0 SPI
#   -a <target> PARA_ASIL_TARGET of the DUT: 0 none (default), 1 ASIL B set, 2 ASIL D set
#   -r <dir>  take the m_ospi*.sv files from <dir> (for example an unmodified copy)
#   -old      build the unit benches with OLD_RTL (pre-BUG-007 port lists) for fail-before runs
# Controller engine bench: TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW TC_PHASE_EDGE
#   TC_WORD_LEN TC_RX_OVERFLOW TC_UNDERFLOW_EDGE TC_RX_STALL TC_IDLE_CPOL TC_ILLEGAL_ENC TC_CS_GLITCH
# Target engine bench: TC_TGT_TX_ORDER TC_TGT_FALSE_TXERR TC_TGT_PARTIAL TC_TGT_EVENTS
# Top bench: TC_TOP_FLUSH TC_TOP_ERR_CLASS TC_TOP_ROLE_VETO TC_TOP_XIP_EVENTS TC_TOP_XIP_STALL
#   TC_TOP_XIP_CFG TC_TOP_XIP_TGTCS TC_TOP_STATUS TC_TOP_TGT_ERR TC_TOP_TGT_EVENTS
#   TC_TOP_TGT_CLKSEL TC_TOP_HEAD_RACE TC_TOP_PARAM (expects an elaboration error)
#   TC_TOP_TGT_LATE_RST TC_TOP_CMD_ORDER TC_TOP_AXI_RST TC_TOP_APB_RST
#   TC_TOP_XIP_CDC TC_TOP_CTRL_CDC (built with cdc_jitter_cells.sv in place of VLSIT_CELL_SYNC_2FF_RN)
# Structural checks: TC_CDC_SYNC_CELLS (no plain-flop synchroniser), TC_NO_LATCH (no latch),
#   TC_TIMING_600 (syn/run_syn.sh: 600 MHz and 17 cells per path, needs yosys and Python),
#   TC_SDC_PERIODS (sdc/m_ospi.sdc loaded by sdc_check.tcl with tclsh),
#   TC_AFIFO_PIN (checked-out 001_AsyncGrayFIFO commit equals the pin in rtl/filelist.f)
#   TC_DCLS_STRUCT (dcls_check.py, only with -a 1 or 2: each lockstep region has one clock, no
#   synchroniser, and inputs from flops or ports of the same clock)
# FIFO contract bench: TC_AFIFO_CONTRACT (m_ospi_async_fifo semantics OSPI relies on)
HERE=$(cd "$(dirname "$0")" && pwd)
RTL=$HERE/../../rtl
WS=$HERE/../../..
OUT=
MODE=2
ASIL=0
TCS=""
DEF=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -r) RTL=$2; shift 2 ;;
    -m) MODE=$2; shift 2 ;;
    -a) ASIL=$2; shift 2 ;;
    -sdc) SDC_ARG=$2; shift 2 ;;
    -old) DEF="-DOLD_RTL"; shift ;;
    *) TCS="$TCS $1"; shift ;;
  esac
done
ENG_TCS="TC_INVALID_CMD TC_CMD_ONLY TC_WRITE_MODES TC_TX_UNDERFLOW TC_PHASE_EDGE TC_WORD_LEN \
 TC_RX_OVERFLOW TC_UNDERFLOW_EDGE TC_RX_STALL TC_IDLE_CPOL TC_ILLEGAL_ENC TC_CS_GLITCH"
TGT_TCS="TC_TGT_TX_ORDER TC_TGT_FALSE_TXERR TC_TGT_PARTIAL TC_TGT_EVENTS"
TOP_TCS="TC_TOP_FLUSH TC_TOP_ERR_CLASS TC_TOP_ROLE_VETO TC_TOP_XIP_EVENTS TC_TOP_XIP_STALL \
 TC_TOP_XIP_CFG TC_TOP_XIP_TGTCS TC_TOP_STATUS TC_TOP_TGT_ERR TC_TOP_TGT_EVENTS \
 TC_TOP_TGT_CLKSEL TC_TOP_HEAD_RACE TC_TOP_PARAM TC_TOP_XIP_CDC TC_TOP_CTRL_CDC TC_TOP_SCAN \
 TC_TOP_ID TC_TOP_BUSY TC_TOP_XIP_ABYTES TC_TOP_IRQ_INJ TC_TOP_TGT_LATE_RST TC_TOP_CMD_ORDER \
 TC_TOP_AXI_RST TC_TOP_APB_RST"
STRUCT_TCS="TC_CDC_SYNC_CELLS TC_NO_LATCH TC_SDC_PERIODS TC_AFIFO_PIN TC_FILELIST TC_SCAN_CONTROL \
 TC_TIMING_600"
FIFO_TCS="TC_AFIFO_CONTRACT"
SDC=$HERE/../../sdc/m_ospi.sdc
[ "$ASIL" = 2 ] && FIFO_TCS="$FIFO_TCS TC_FIFO_PTR"
[ "$ASIL" = 0 ] || STRUCT_TCS="$STRUCT_TCS TC_DCLS_STRUCT"
[ -z "$TCS" ] && TCS="$ENG_TCS $TGT_TCS $TOP_TCS $FIFO_TCS $STRUCT_TCS"
[ -n "$SDC_ARG" ] && SDC=$SDC_ARG
S=; [ "$ASIL" = 0 ] || S=_a$ASIL
: "${OUT:=$HERE/../sim/bug_m$MODE$S}"
mkdir -p "$OUT"
AFIFO="$WS/000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv $WS/000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv"
# An RTL copy without scan ports (before BUG-043) is built with NO_SCAN.
grep -q i_scan_mode "$RTL/m_ospi.sv" || DEF="$DEF -DNO_SCAN"
# An RTL copy without PARA_ASIL_TARGET is version 1.0: no safety ports, and no such parameter to set.
PA=PARA_ASIL_TARGET; SAMPLER=$RTL/m_ospi_sdr_sampler.sv
grep -q $PA "$RTL/m_ospi.sv" || { DEF="$DEF -DNO_ASIL"; PA=; SAMPLER=; }
CSR=$HERE/../../rtl/csr; [ -d "$RTL/csr" ] && CSR=$RTL/csr
# Top-level file set: shared cells and libraries, the AFIFO, then every m_ospi*.sv and the CSR.
TOP_FILES="$(ls "$WS"/000_Common/rtl_cells/*.sv "$WS"/000_Common/rtl_lib/*.sv) \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_mem.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_sync.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_rd.sv $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_wr.sv \
 $WS/001_AsyncGrayFIFO/rtl/m_vlsit_afifo_top.sv $(ls "$RTL"/m_ospi*.sv) \
 $CSR/m_vlsit_csr_sync.sv $CSR/m_vlsit_csr_ospi.sv"
# TC_TOP_XIP_CDC replaces the synchroniser cell with the CDC jitter model (BUG-015).
JIT_FILES="$(echo $TOP_FILES | tr ' ' '\n' | grep -v '/VLSIT_CELL_SYNC_2FF_RN.sv$' | tr '\n' ' ') $HERE/cdc_jitter_cells.sv"
STATUS=0
for TC in $TCS; do
  LOG="$OUT/$TC.log"; rm -f "$LOG"
  case " $TGT_TCS " in *" $TC "*) BENCH=tgt ;; *)
    case " $TOP_TCS " in *" $TC "*) BENCH=top ;; *)
      case " $FIFO_TCS " in *" $TC "*) BENCH=fifo ;; *) BENCH=eng ;; esac ;; esac ;; esac; [ $TC = TC_FIFO_PTR ] && BENCH=ptr
  if [ "$TC" = "TC_CDC_SYNC_CELLS" ]; then
    # BUG-033: every clock-domain synchroniser is a VLSIT_CELL_SYNC_* library cell; a flop chain
    # written as "<name>_sync_1 <= <signal>" in RTL is reported.
    grep -nE "_sync_?[12][a-z_]* *<= *[a-zA-Z~]" "$RTL"/m_ospi*.sv | grep -v "<= *1'b" > "$LOG" 2>&1
    if [ -s "$LOG" ]; then R="TEST $TC FAIL ($(wc -l < "$LOG") plain-flop synchroniser stage(s))"
    else R="TEST $TC PASS"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_NO_LATCH" ]; then
    # BUG-036: no latch cell and no always_latch in the IP RTL.
    grep -nE "VLSIT_CELL_LAT_|always_latch" "$RTL"/m_ospi*.sv > "$LOG" 2>&1
    if [ -s "$LOG" ]; then R="TEST $TC FAIL ($(wc -l < "$LOG") latch reference(s))"
    else R="TEST $TC PASS"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_AFIFO_PIN" ]; then
    # BUG-037: the shared AFIFO in use must be the commit OSPI was verified with.
    PIN=$(sed -n 's/^[#/]* DEPENDENCY 001_AsyncGrayFIFO \([0-9a-f]*\).*/\1/p' "$RTL/filelist.f" | tr -d '\r')
    CUR=$(git -C "$WS/001_AsyncGrayFIFO" rev-parse HEAD 2>/dev/null)
    { echo "pin: ${PIN:-none}"; echo "checked out: ${CUR:-unknown}"; } > "$LOG"
    if [ -z "$PIN" ]; then R="TEST $TC FAIL (no 001_AsyncGrayFIFO pin in rtl/filelist.f)"
    elif [ -z "$CUR" ]; then R="TEST $TC FAIL (001_AsyncGrayFIFO commit unknown)"
    else case "$CUR" in "$PIN"*) R="TEST $TC PASS" ;;
      *) R="TEST $TC FAIL (AFIFO $CUR differs from pin $PIN: run TC_AFIFO_CONTRACT and the full regression, then update the pin)" ;;
    esac; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_TIMING_600" ]; then
    # BUG-038..BUG-041: no path over 1667 ps or 17 cells in three configurations (syn/run_syn.sh).
    for C in def xip max; do
      sh "$HERE/../../syn/run_syn.sh" $C "$OUT/$TC.$C" -m $MODE ${PA:+-a $ASIL} -r "$RTL" > "$OUT/$TC.$C.txt" 2>&1 &
    done
    wait
    for C in def xip max; do echo "$C: $(tail -n 1 "$OUT/$TC.$C.txt")"; done > "$LOG"
    if [ "$(grep -c 'RESULT: PASS' "$LOG")" = 3 ]; then R="TEST $TC PASS"
    else R="TEST $TC FAIL ($(tr '\n' ' ' < "$LOG"))"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_FILELIST" ]; then
    # BUG-042: rtl/filelist.f alone elaborates m_ospi, with and without VLSIT_SYNTHESIS.
    FL=$(tr -d '\r' < "$RTL/filelist.f" | sed '/^ *#/d;/^ *\/\//d;/\.sv/!d' | sed "s|^\.\./\.\./|$WS/|;t;s|^|$RTL/|")
    : > "$LOG"; R="TEST $TC PASS"
    for D in "" "-DVLSIT_SYNTHESIS"; do
      iverilog -g2012 $D -Pm_ospi.PARA_SPI_MODE=$MODE ${PA:+-Pm_ospi.$PA=$ASIL} -s m_ospi -o "$OUT/$TC.vvp" $FL > "$LOG.one" 2>&1 || R="TEST $TC FAIL (${D:-no define}: \
$(grep -c 'referenced .* times' "$LOG.one") modules missing)"
      cat "$LOG.one" >> "$LOG"
    done
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_SCAN_CONTROL" ]; then
    # BUG-043: with i_scan_mode tied to 1 (0), look at the clock and reset of every flop.
    # yosys is a native Windows program there, so it gets native paths.
    F=$TOP_FILES; D=$OUT
    command -v cygpath > /dev/null 2>&1 && { F=$(cygpath -m $TOP_FILES); D=$(cygpath -m "$OUT"); }
    for M in "scan 1" "func 0"; do
      set -- $M; J=$D/$TC.$1
      cat > "$J.ys" <<Y
plugin -i slang
read_slang --top m_ospi -G PARA_XIP_SIZE_BYTES=32'h01000000 -G PARA_SPI_MODE=$MODE ${PA:+-G $PA=$ASIL} -D VLSIT_SYNTHESIS $(echo $F)
hierarchy -check -top m_ospi
proc
memory_map
flatten
connect -set i_scan_mode 1'b$2
opt -full
write_json $J.json
Y
      { yosys -Q -q "$J.ys" && "${PYTHON:-python}" "$HERE/scan_check.py" "$J.json" $1; } > "$J.txt" 2>&1 &
    done
    wait
    cat "$OUT/$TC.scan.txt" "$OUT/$TC.func.txt" > "$LOG"
    if [ "$(grep -c '^SCAN_CHECK .* PASS' "$LOG")" = 2 ]; then R="TEST $TC PASS"
    else R="TEST $TC FAIL (see $LOG)"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_DCLS_STRUCT" ]; then
    F=$TOP_FILES; command -v cygpath > /dev/null 2>&1 && F=$(cygpath -m $TOP_FILES)
    J=$OUT/$TC; command -v cygpath > /dev/null 2>&1 && J=$(cygpath -m "$J")
    cat > "$J.ys" <<Y
plugin -i slang
read_slang --top m_ospi -G PARA_SPI_MODE=$MODE -G PARA_ASIL_TARGET=$ASIL -G PARA_XIP_SIZE_BYTES=32'h01000000 -D VLSIT_SYNTHESIS --keep-hierarchy $(echo $F)
hierarchy -check -top m_ospi
proc
memory_map
simplemap
flatten
write_json $J.json
Y
    { yosys -Q -q "$J.ys" && "${PYTHON:-python}" "$HERE/dcls_check.py" "$J.json" $ASIL; } > "$LOG" 2>&1
    if grep -q '^DCLS_CHECK PASS' "$LOG"; then R="TEST $TC PASS"; else R="TEST $TC FAIL (see $LOG)"; fi
    echo "$R" >> "$LOG"
  elif [ "$TC" = "TC_SDC_PERIODS" ]; then
    tclsh "$HERE/sdc_check.tcl" "$SDC" > "$LOG" 2>&1
    R=$(grep "^TEST $TC" "$LOG")
  elif [ "$TC" = "TC_TOP_PARAM" ]; then
    # Section 8 ranges: a value just outside is rejected by name, both range ends elaborate.
    # Elaborated with the slang front end of yosys: Icarus builds a 2^31-bit vector for depth 1
    # before it reports the error. Four at a time; each writes its verdict to its own file.
    F=$TOP_FILES; command -v cygpath > /dev/null 2>&1 && F=$(cygpath -m $TOP_FILES)
    F=$(echo $F)
    rm -f "$OUT/$TC".[0-9]*; I=0
    for V in "bad AXI_ADDR_W=31" "bad AXI_ADDR_W=65" "bad AXI_DATA_W=16" "bad AXI_DATA_W=48" \
      "bad AXI_DATA_W=256" "bad AXI_ID_W=0" "bad AXI_ID_W=17" "bad AXI_MAX_BURST=0" "bad AXI_MAX_BURST=17" \
      "bad SPI_MODE=3" "bad NUM_CS=0" "bad NUM_CS=17" "bad FIFO_DEPTH=1" "bad FIFO_DEPTH=3" "bad FIFO_DEPTH=24" \
      "bad XIP_SIZE_BYTES=32'h80000001 XIP_BASE_ADDR=32'h80000000" \
      "ok AXI_ADDR_W=32 AXI_DATA_W=32 AXI_ID_W=1 AXI_MAX_BURST=1 NUM_CS=1 FIFO_DEPTH=2" \
      "ok AXI_ADDR_W=64 AXI_DATA_W=128 AXI_ID_W=16 AXI_MAX_BURST=16 NUM_CS=16 FIFO_DEPTH=64" \
      "ok XIP_SIZE_BYTES=32'h80000000 XIP_BASE_ADDR=32'h80000000" "ok SPI_MODE=0" "ok SPI_MODE=1" \
      ${PA:+"bad ASIL_TARGET=3" "ok ASIL_TARGET=1" "ok ASIL_TARGET=2"}; do
      set -- $V; KIND=$1; NAME=${2%%=*}; shift; P=""
      for X in "$@"; do P="$P -G PARA_$X"; done
      I=$((I + 1)); O=$OUT/$TC.$I
      { M=0; yosys -Q -q -m slang -p "read_slang --top m_ospi $P -D VLSIT_SYNTHESIS $F" > "$O.one" 2>&1 || M=1
        if [ $KIND = bad ]; then
          [ $M = 1 ] && grep -q "unknown module 'm_ospi_illegal_para_$(echo $NAME | tr 'A-Z' 'a-z')'" "$O.one" && M=ok
        else [ $M = 0 ] && M=ok; fi
        if [ $M = ok ]; then echo "$KIND $*: as expected"
        else echo "$KIND $*: WRONG"; head -5 "$O.one"; fi > "$O.txt"; } &
      [ $((I % 4)) = 0 ] && wait
    done
    wait
    cat "$OUT/$TC".[0-9]*.txt > "$LOG"; N=$((I - $(grep -c 'as expected$' "$LOG")))
    if [ $N = 0 ]; then R="TEST $TC PASS"; else R="TEST $TC FAIL ($N parameter sets, see $LOG)"; fi
    echo "$R" >> "$LOG"
  else
    case $BENCH in
      fifo) # The smallest, the default and the largest synthesised depth (BUG-039 local storage).
           for D in 2 64 16; do
             iverilog -g2012 -P tb_ospi_afifo_contract.DEPTH=$D -s tb_ospi_afifo_contract \
               -o "$OUT/$TC.vvp" "$HERE/tb_ospi_afifo_contract.sv" $AFIFO \
               $(ls "$RTL"/m_ospi_async_fifo.sv "$RTL"/m_ospi_fifo_mem.sv 2>/dev/null) >> "$LOG" 2>&1
             [ $D = 16 ] || vvp -n "$OUT/$TC.vvp" +TC=$TC.D$D >> "$LOG" 2>&1
           done ;;
      ptr) # Each threshold of the IP (1, and the depth minus 1) at the smallest, default and largest depth.
           for D in 2:1 4:3 64:63 16:15 16:1; do
             iverilog -g2012 -P tb_ospi_fifo_ptr.DEPTH=${D%:*} -P tb_ospi_fifo_ptr.THR=${D#*:} -s tb_ospi_fifo_ptr \
               -o "$OUT/$TC.vvp" "$HERE/tb_ospi_fifo_ptr.sv" $AFIFO "$RTL"/m_ospi_async_fifo.sv "$RTL"/m_ospi_fifo_mem.sv \
               "$RTL"/m_ospi_fifo_ptr_chk.sv >> "$LOG" 2>&1
             [ $D = 16:1 ] || vvp -n "$OUT/$TC.vvp" +TC=$TC.D${D%:*} >> "$LOG" 2>&1
           done ;;
      tgt) iverilog -g2012 $DEF -s tb_ospi_tgt_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_ospi_tgt_engine_bugs.sv" \
             $AFIFO $WS/000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv \
             $WS/000_Common/rtl_cells/VLSIT_CELL_MUX2.sv $(ls "$RTL"/m_ospi_async_fifo.sv "$RTL"/m_ospi_fifo_mem.sv 2>/dev/null) "$RTL/m_ospi_target_engine.sv" > "$LOG" 2>&1 ;;
      top) F="$TOP_FILES"; case "$TC" in TC_TOP_XIP_CDC|TC_TOP_CTRL_CDC) F="$JIT_FILES" ;; esac
           iverilog -g2012 $DEF -Ptb_ospi_top_bugs.SPIM=$MODE -Ptb_ospi_top_bugs.ASIL=$ASIL -s tb_ospi_top_bugs -o "$OUT/$TC.vvp" "$HERE/tb_ospi_top_bugs.sv" "$HERE/../env/ospi_bus_code.sv" \
             $F > "$LOG" 2>&1 ;;
      *)   iverilog -g2012 $DEF -Ptb_ospi_ctrl_engine_bugs.SPIM=$MODE -s tb_ospi_ctrl_engine_bugs -o "$OUT/$TC.vvp" "$HERE/tb_ospi_ctrl_engine_bugs.sv" \
             "$RTL/m_ospi_controller_engine.sv" $SAMPLER > "$LOG" 2>&1 ;;
    esac
    vvp -n "$OUT/$TC.vvp" +TC=$TC >> "$LOG" 2>&1
    R=$(grep "^TEST $TC " "$LOG")
    grep -q "^TEST $TC\.D.* FAIL" "$LOG" && R="TEST $TC FAIL (another FIFO depth, see $LOG)"
  fi
  [ -z "$R" ] && R="TEST $TC FAIL (no result, see $LOG)"
  echo "$R"
  case "$R" in *PASS*) ;; *) STATUS=1 ;; esac
done
exit $STATUS
