# -----------------------------------------------------------------------------------------------
# File        : m_ospi.sdc
# Design      : m_ospi (033_OSPI_Controller)
# Status      : Block SDC (BUG-035). Written from spec sections 7.1, 7.2 and 17.1 and the RTL clock
#               structure. The IP limit is 600 MHz (DEC-005); the SoC may run slower, so the four
#               primary periods are Tcl variables the integrator sets before sourcing this file:
#                 OSPI_APB_PERIOD, OSPI_AXI_PERIOD, OSPI_SERIAL_PERIOD, OSPI_TGT_PERIOD (ns)
#               OSPI_SPI_MODE must equal PARA_SPI_MODE of the instance (default 2). For mode 2 the
#               integrator also sets the data-strobe timing at the block pins (ns):
#                 OSPI_DQS_PERIOD  period of i_spi_dqs, at least 4 x OSPI_SERIAL_PERIOD
#                 OSPI_DQS_SU      data valid before each strobe edge
#                 OSPI_DQS_HO      data valid after each strobe edge
#               OSPI_ASIL_TARGET must equal PARA_ASIL_TARGET of the instance (default 0). Targets 1
#               and 2 have a second strobe capture (SM-13) with its own inverted strobe clock.
#               A variable left unset falls back to a default and prints a warning; sign-off
#               needs all four set. Every exception is reviewed at integration (spec 17.1.3).
# Method      : the source clocks are mutually asynchronous. Instead of set_clock_groups
#               (which would also remove the bounds below), every inter-domain path is limited
#               with set_max_delay -datapath_only to one destination period and its hold check is
#               removed. That keeps bundled mailbox data and gray pointers skew-bounded.
# -----------------------------------------------------------------------------------------------

# ---- Primary clock periods (ns): integrator values, defaults only for early runs ----
foreach {ospi_var ospi_def} {OSPI_APB_PERIOD 10.0 OSPI_AXI_PERIOD 5.0 OSPI_SERIAL_PERIOD 5.0 \
                             OSPI_TGT_PERIOD 20.0} {
  if {![info exists $ospi_var]} {
    puts "WARNING: m_ospi.sdc: $ospi_var not set, using the default $ospi_def ns"
    set $ospi_var $ospi_def
  }
}

if {![info exists OSPI_SPI_MODE]} { set OSPI_SPI_MODE 2 }
if {![info exists OSPI_ASIL_TARGET]} { set OSPI_ASIL_TARGET 0 }
if {$OSPI_SPI_MODE == 2} {
  # The shortest SCLK period of an 8D command is four serial clocks (CLKDIV = 1).
  foreach {ospi_var ospi_def} [list OSPI_DQS_PERIOD [expr {4.0 * $OSPI_SERIAL_PERIOD}] \
                                    OSPI_DQS_SU     [expr {0.4 * $OSPI_SERIAL_PERIOD}] \
                                    OSPI_DQS_HO     [expr {0.4 * $OSPI_SERIAL_PERIOD}]] {
    if {![info exists $ospi_var]} {
      puts "WARNING: m_ospi.sdc: $ospi_var not set, using the default $ospi_def ns"
      set $ospi_var $ospi_def
    }
  }
}

# ---- Functional mode: the scan controls are inactive (BUG-043) ----
# The scan muxes then pass the functional clocks and resets. Scan shift and capture need their own
# mode file from the SoC DFT flow: i_scan_mode = 1, clocks on i_clk_scan and the functional clock pins.
set_case_analysis 0 [get_ports i_scan_mode]

# ---- Primary clocks ----
create_clock -name CLK_APB    -period $OSPI_APB_PERIOD    [get_ports i_clk_apb]
create_clock -name CLK_AXI    -period $OSPI_AXI_PERIOD    [get_ports i_clk_axi]
create_clock -name CLK_SERIAL -period $OSPI_SERIAL_PERIOD [get_ports i_clk_serial]
create_clock -name CLK_TGT    -period $OSPI_TGT_PERIOD    [get_ports i_clk_spi_tgt]
# Target CS clocks the two TX-head state flops at the CS-active edge (BUG-036). One CS event per
# frame, so the SCLK period is a safe upper bound on its rate.
create_clock -name CLK_TGT_CS -period $OSPI_TGT_PERIOD    [get_ports i_spi_cs_tgt_n]

# ---- Controller SCLK output: both SCLK flops (SDR and 8D engine) toggle at most once per
#      i_clk_serial cycle; the clock mux between them switches only while CS is high ----
create_generated_clock -name CLK_SCLK -source [get_ports i_clk_serial] -divide_by 2 \
  [get_ports o_clk_spi_ctrl]

# ---- Target sample/shift clocks: SCLK or inverted SCLK, selector from an APB flop ----
create_generated_clock -name CLK_TGT_N -source [get_ports i_clk_spi_tgt] -invert -combinational \
  [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN]
create_generated_clock -name CLK_TGT_SAMPLE_R -source [get_ports i_clk_spi_tgt] -combinational \
  -master_clock CLK_TGT [get_pins u_tgt_fifo_clk/u_dont_touch_sam_clk_mux/Z]
create_generated_clock -name CLK_TGT_SAMPLE_F -source [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN] \
  -combinational -master_clock CLK_TGT_N -add [get_pins u_tgt_fifo_clk/u_dont_touch_sam_clk_mux/Z]
create_generated_clock -name CLK_TGT_SHIFT_R -source [get_ports i_clk_spi_tgt] -combinational \
  -master_clock CLK_TGT [get_pins u_tgt_fifo_clk/u_dont_touch_tgt_clk_mux/Z]
create_generated_clock -name CLK_TGT_SHIFT_F -source [get_pins u_tgt_fifo_clk/u_dont_touch_sclk_inverter/ZN] \
  -combinational -master_clock CLK_TGT_N -add [get_pins u_tgt_fifo_clk/u_dont_touch_tgt_clk_mux/Z]
# Only one input of each clock mux is selected at a time.
set_clock_groups -logically_exclusive -group CLK_TGT_SAMPLE_R -group CLK_TGT_SAMPLE_F
set_clock_groups -logically_exclusive -group CLK_TGT_SHIFT_R  -group CLK_TGT_SHIFT_F

# ---- Read data strobe of 8D-8D-8D: true and inverted strobe clock the capture flops ----
if {$OSPI_SPI_MODE == 2} {
  set OSPI_DQS_HALF [expr {$OSPI_DQS_PERIOD / 2.0}]
  create_clock -name CLK_DQS -period $OSPI_DQS_PERIOD [get_ports i_spi_dqs]
  create_generated_clock -name CLK_DQS_N -source [get_ports i_spi_dqs] -invert -combinational \
    [get_pins u_ctrl_core/gen_ddr.gen_capture.u_dqs_capture/u_dont_touch_dqs_inv/ZN]
  # Second capture of the safety mechanism SM-13: the same strobe through its own inverter.
  if {$OSPI_ASIL_TARGET > 0} {
    create_generated_clock -name CLK_DQS_DUP_N -source [get_ports i_spi_dqs] -invert -combinational \
      [get_pins gen_safe.u_capture_dup/gen_ddr.u_dqs_capture_dup/u_dont_touch_dqs_inv/ZN]
  }
  # The strobe is centred: data changes between two strobe edges and is captured by the next one.
  # The hold check of the capture flops uses the time the data stays valid after that edge.
  set OSPI_DQS_MAX [expr {$OSPI_DQS_HALF - $OSPI_DQS_SU}]
  set_input_delay -max $OSPI_DQS_MAX -clock CLK_DQS             [get_ports {i_spi_io_i[*]}]
  set_input_delay -min $OSPI_DQS_HO  -clock CLK_DQS             [get_ports {i_spi_io_i[*]}]
  set_input_delay -max $OSPI_DQS_MAX -clock CLK_DQS -clock_fall -add_delay [get_ports {i_spi_io_i[*]}]
  set_input_delay -min $OSPI_DQS_HO  -clock CLK_DQS -clock_fall -add_delay [get_ports {i_spi_io_i[*]}]
}

# ---- Asynchronous crossings: bounded data path, no hold check ----
# Domain sets: APB | AXI | SERIAL (+ SCLK) | TARGET (SCLK, inverted SCLK, sample, shift, CS) |
# DQS (strobe and inverted strobe, mode 2 only).
# DQS to SERIAL carries the Gray write pointer and the capture buffer; a buffer entry is read only
# after its pointer has passed the synchroniser. SERIAL to DQS is the capture enable, used as an
# asynchronous reset that changes only while the strobe rests.
set OSPI_DOM(APB)    [get_clocks CLK_APB]
set OSPI_DOM(AXI)    [get_clocks CLK_AXI]
set OSPI_DOM(SERIAL) [get_clocks {CLK_SERIAL CLK_SCLK}]
set OSPI_DOM(TGT)    [get_clocks {CLK_TGT CLK_TGT_N CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F CLK_TGT_CS}]
# Destination bound: the smallest period of the destination set. The target domain uses both
# SCLK edges, so its bound is half the SCLK period.
set OSPI_PER(APB)    $OSPI_APB_PERIOD
set OSPI_PER(AXI)    $OSPI_AXI_PERIOD
set OSPI_PER(SERIAL) $OSPI_SERIAL_PERIOD
set OSPI_PER(TGT)    [expr {$OSPI_TGT_PERIOD / 2.0}]
set OSPI_DOM_LIST {APB AXI SERIAL TGT}
if {$OSPI_SPI_MODE == 2} {
  lappend OSPI_DOM_LIST DQS
  set ospi_dqs_clocks {CLK_DQS CLK_DQS_N}
  if {$OSPI_ASIL_TARGET > 0} { lappend ospi_dqs_clocks CLK_DQS_DUP_N }
  set OSPI_DOM(DQS) [get_clocks $ospi_dqs_clocks]
  set OSPI_PER(DQS) $OSPI_DQS_HALF
}
foreach src $OSPI_DOM_LIST {
  foreach dst $OSPI_DOM_LIST {
    if {$src ne $dst} {
      set_max_delay -datapath_only -from $OSPI_DOM($src) -to $OSPI_DOM($dst) $OSPI_PER($dst)
      set_false_path -hold -from $OSPI_DOM($src) -to $OSPI_DOM($dst)
    }
  }
}
# Inside the target set, CS and SCLK have no fixed phase: the TX-head flops are written at CS fall
# and read from the first SCLK edge, so that path is bounded like a crossing (BUG-036).
set_max_delay -datapath_only -from [get_clocks CLK_TGT_CS] \
  -to [get_clocks {CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}] $OSPI_PER(TGT)
# CS rising clears the frame flops, which the target flops sample at the last SCLK edge. The external
# controller keeps at least half an SCLK period from that edge to CS rising (spec 6.6), so the CS path
# may be faster than the SCLK tree by at most that time (RDC G-04). The path runs through the
# asynchronous clear pins of the frame flops: enable that arc in the STA tool, or add its
# clear-to-output delay to the margin.
set_min_delay [expr {-$OSPI_PER(TGT)}] -from [get_clocks CLK_TGT_CS] \
  -to [get_clocks {CLK_TGT_SAMPLE_R CLK_TGT_SAMPLE_F CLK_TGT_SHIFT_R CLK_TGT_SHIFT_F}]

# ---- Reset paths (RDC G-05) ----
# The raw reset pins drive only the asynchronous pins of the reset synchronisers. Recovery and removal
# of the synchronised resets inside APB, AXI and SERIAL stay timed.
set_false_path -from [get_ports {i_rst_n_apb i_rst_n_axi i_rst_n_serial}]
# The target reset is released on i_clk_apb with no relation to SCLK. The target enable is 0 at that
# time (BUG-051), so every SCLK-clocked target flop holds its value and needs no recovery check. The
# two flops clocked by CS falling settle before the first SCLK edge (CDC-005). The enable flops,
# which use the same reset on i_clk_apb, stay timed.
set_false_path -through [get_pins u_rst_sync/u_dont_touch_scan_rst_target/Z] -to $OSPI_DOM(TGT)

# ---- Target CS as data: it goes only to library synchroniser cells (BUG-033) ----
set_false_path -from [get_ports i_spi_cs_tgt_n] \
  -to [get_pins -hierarchical {*u_dont_touch_cfg_sync*/D *u_dont_touch_cs_sync_apb/D}]
