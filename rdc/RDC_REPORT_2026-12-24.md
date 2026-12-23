# RDC analysis of m_ospi, 2026-12-24

Manual analysis. No RDC tool was run and this is not a sign-off.

The APB, AXI, serial and target resets are those of 017_QSPI_Controller. Its RDC review of 2026-12-23 has seven groups, G-01 to G-07, and they apply to this IP as well. That report shows them without a decision by the engineer. The main ones for an integrator:

| Group | Subject |
|---|---|
| G-01 | The target can start inside an external frame when the serial reset is released late |
| G-02 | A command can overtake the CTRL value it depends on and is flushed |
| G-03 | The first XIP read right after the AXI release can use the reset profile |
| G-04 | Nothing keeps CS rising away from the last target SCLK edge |
| G-06 | Resetting one domain alone breaks mailboxes and FIFOs: reset all inputs together |

## New reset: strobe domain

| Item | Value |
|---|---|
| Reset | `reg_cap_en` of `m_ospi_ddr_engine`, active low, asynchronous |
| Scope | Write pointer of `m_ospi_dqs_capture` (binary and Gray) |
| Assertion | With the serial reset, and at the end or abort of each 8D read. The read pointer is cleared by the same signal |
| Release | First dummy cycle of an 8D read, at least four `i_clk_serial` cycles before the first data pair at the shortest dummy count. The strobe rests then, so recovery and removal are met without a synchronizer |
| Effect on the serial side | The Gray pointer may jump to 0 while its synchronizer runs. `o_pair_avail` can then be wrong for two cycles, but the engine reads it only inside a read, and CS high plus the command phase lie in between |
| Storage | `reg_rise_byte` and `reg_mem` have no reset; they are read only after a write |
| Scan | `i_rst_n_scan` replaces the reset in scan mode (`TC_SCAN_CONTROL`) |

TEST-020 resets the IP in the middle of 8D reads and writes and checks that the next read is correct.
