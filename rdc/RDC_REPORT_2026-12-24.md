# RDC analysis of m_ospi, 2026-12-24

Manual analysis. No RDC tool was run and this is not a sign-off.

The APB, AXI, serial and target resets are those of 017_QSPI_Controller. Its RDC review of 2026-12-23 has seven findings, which apply to this IP as well (G-01 to G-07 here, F-01 to F-07 there). The engineer decided them for this IP on 2026-12-24.

| Group | Subject | Decision | Result or condition |
|---|---|---|---|
| G-01 | The target can start inside an external frame when the serial reset is released late | Fix RTL | BUG-051: the target enable and framing flops use the target reset. `TC_TOP_TGT_LATE_RST` |
| G-02 | A command can overtake the CTRL value it depends on and is flushed | Fix RTL | BUG-052: a command waits in APB until the serial domain has acknowledged the newest CTRL value. `TC_TOP_CMD_ORDER` |
| G-03 | The first XIP read right after the AXI release can use the reset profile | Waive | Software keeps the settling time of specification section 11.2. Not valid for a CPU that boots from the XIP window without being held |
| G-04 | Nothing keeps CS rising away from the last target SCLK edge | Fix SDC | `set_min_delay` (EXC-004), and half an SCLK period in specification section 6.6 |
| G-05 | The SDC does not describe the reset paths | Fix SDC | Two false paths (EXC-007, EXC-008). EXC-008 relies on the fix of G-01 |
| G-06 | Resetting one domain alone breaks mailboxes and FIFOs | Waive | All three resets are LOW together for one minimum reset pulse (specification section 7.3) |
| G-07 | FIFO storage and read registers have no reset | No action | By design: the data is used only after a write |

Both RTL defects were shown on this IP before the fix: the two tests failed in all three builds on commit `e4f3878` and pass after it. The SDC is checked for these commands by `TC_SDC_PERIODS`; it was not run in an STA tool.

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
