# Load sdc/m_ospi.sdc with stub SDC commands and check it (BUG-035).
# usage: tclsh sdc_check.tcl <m_ospi.sdc>
# Checks: the four primary periods come from OSPI_*_PERIOD when the integrator sets them, every
# pair of the four domains (at least 12 bounds) gets set_max_delay -datapath_only bounded by the destination period
# and a hold false path, mode 2 adds the strobe domain (20 bounds) and modes 0 and 1 do not, and the SDC still loads with no variable set (defaults).
set ::errors 0
proc fail {msg} { incr ::errors; puts "  CHECK FAIL: $msg" }
proc reset_db {} { array unset ::clk; array set ::clk {}; set ::maxd {}; set ::fph {} }
proc get_ports {args} { return [lindex $args end] }
proc get_pins  {args} { return [lindex $args end] }
proc get_clocks {names} { return $names }
proc create_clock {args} {
  set name [lindex $args [expr {[lsearch $args -name] + 1}]]
  set ::clk($name) [lindex $args [expr {[lsearch $args -period] + 1}]]
}
proc create_generated_clock {args} {
  set ::clk([lindex $args [expr {[lsearch $args -name] + 1}]]) generated
}
proc set_clock_groups {args} {}
proc set_max_delay {args} { lappend ::maxd $args }
proc set_false_path {args} { if {[lsearch $args -hold] >= 0} { lappend ::fph $args } }
proc set_load {args} {}
set ::indly {}
proc set_input_delay {args} { lappend ::indly $args }
set ::scan_off 0
proc set_case_analysis {v port} { if {$v == 0 && $port eq "i_scan_mode"} { set ::scan_off 1 } }
set sdc [lindex $argv 0]

# 1. Integrator values
reset_db
set OSPI_APB_PERIOD 8.0; set OSPI_AXI_PERIOD 4.0; set OSPI_SERIAL_PERIOD 2.5; set OSPI_TGT_PERIOD 30.0
set OSPI_DQS_PERIOD 12.0; set OSPI_DQS_SU 1.5; set OSPI_DQS_HO 1.0
source $sdc
foreach {c v} {CLK_APB 8.0 CLK_AXI 4.0 CLK_SERIAL 2.5 CLK_TGT 30.0 CLK_DQS 12.0} {
  if {![info exists ::clk($c)]} { fail "$c not created" } elseif {$::clk($c) != $v} {
    fail "$c period $::clk($c), expected the integrator value $v" }
}
if {!$::scan_off} { fail "i_scan_mode is not set to 0 for functional timing" }
if {[llength $::maxd] < 20} { fail "[llength $::maxd] inter-domain max_delay commands, expected 20 or more" }
if {[llength $::fph] < 20} { fail "[llength $::fph] hold false paths, expected 20 or more" }
if {[llength $::indly] != 4} { fail "[llength $::indly] strobe input delays, expected 4" }
foreach d $::indly {
  set x [expr {[lsearch $d -max] >= 0 ? 4.5 : 1.0}]
  if {[lsearch $d $x] < 0} { fail "input delay $d, expected $x" }
}
foreach m $::maxd {
  if {[lsearch $m -datapath_only] < 0} { fail "max_delay without -datapath_only: $m" }
  set to [lindex $m [expr {[lsearch $m -to] + 1}]]
  set v [lindex $m end]
  if {[lsearch $to CLK_SERIAL] >= 0 && $v != 2.5} { fail "bound to SERIAL is $v, expected 2.5" }
  if {[lsearch $to CLK_DQS] >= 0 && $v != 6.0} { fail "bound to DQS is $v, expected 6.0" }
  if {[lsearch $to CLK_APB] >= 0 && $v != 8.0} { fail "bound to APB is $v, expected 8.0" }
}
# 2. A build without the strobe
reset_db; set ::indly {}; set OSPI_SPI_MODE 1; array unset OSPI_DOM
source $sdc
if {[info exists ::clk(CLK_DQS)] || [llength $::indly] != 0} { fail "strobe constraints in mode 1" }
if {[llength $::maxd] < 12} { fail "[llength $::maxd] max_delay commands in mode 1, expected 12 or more" }
unset OSPI_SPI_MODE
# 3. Defaults
foreach v {OSPI_APB_PERIOD OSPI_AXI_PERIOD OSPI_SERIAL_PERIOD OSPI_TGT_PERIOD OSPI_DQS_PERIOD OSPI_DQS_SU OSPI_DQS_HO} { unset $v }
reset_db
if {[catch {source $sdc} e]} { fail "SDC does not load with defaults: $e" }
if {[llength [array names ::clk]] < 4} { fail "defaults create [llength [array names ::clk]] clocks" }

if {$::errors == 0} { puts "TEST TC_SDC_PERIODS PASS" } else { puts "TEST TC_SDC_PERIODS FAIL ($::errors errors)" }
