# CDC analysis of the safety section of m_ospi, 2026-12-26

Manual analysis of the crossings that `PARA_ASIL_TARGET` 1 and 2 add. No CDC tool was run and this is not a sign-off. With value 0 none of this logic is built and the [report of 2026-12-24](CDC_REPORT_2026-12-24.md) is complete.

## Present crossings that became wider

| Crossing | Change | Effect on the crossing |
|---|---|---|
| Controller TX and RX FIFO, XIP response FIFO | 8 code bits in each entry | None: same pointers, same storage structure |
| Indirect command, XIP request, completion, AXI configuration and serial control mailboxes | 16 or 8 code bits in the payload; the AXI configuration also carries the 24-bit AXI watchdog limit | None: the payload is held until the acknowledge, as before |
| AXI configuration and serial control mailboxes | A new transfer every 32768 `i_clk_apb` cycles | None: it uses the same handshake and waits until the mailbox is free |

The check side registers its result before it is used, so a payload bit reaches only flops of the receiving clock.

## New crossings

| Id | Signal | From → to | Mechanism | Why it is safe |
|---|---|---|---|---|
| S-01 | `reg_lat_serial`, `reg_lat_axi` | `i_clk_serial`, `i_clk_axi` → `i_clk_apb` | One `VLSIT_CELL_SYNC_2FF_RN` per bit | A level from a flop, held until S-02 returns. Each bit sets its own status bit; no logic combines them before the status register |
| S-02 | `o_set_serial`, `o_set_axi` (acknowledge) | `i_clk_apb` → `i_clk_serial`, `i_clk_axi` | Same cell per bit | A level from the synchronizer flop of S-01 |
| S-03 | `reg_fail_serial`, `reg_fail_axi`, `reg_fail_apb` | Each domain → the other two | Same cell per bit | Set once and held until reset. The receiver ORs them, and a late bit only delays fail-stop by a cycle |
| S-04 | `reg_arm` | `i_clk_apb` → `i_clk_serial`, `i_clk_axi` | Same cell per bit | A level from a flop with at most one bit set; it is cleared after the alarm of the same checker came back |
| S-05 | First capture mismatch of an indirect read | `i_clk_serial` → `i_clk_apb` | `m_ospi_event_sync` | One event per command. It is sent before the completion of the same command can be sent |
| S-06 | Second strobe capture: pointer, storage and enable | `i_spi_dqs` ↔ `i_clk_serial` | A second `m_ospi_dqs_capture` | As D-01, D-02 and D-03 of the report of 2026-12-24 |

S-06 brings the same data through two synchronizers into one domain. The two copies can therefore be one cycle apart. `m_ospi_capture_dup` waits for its partner and compares the two words only while both are valid; it reports a missing partner after two cycles. No other logic combines the two paths.

## Lockstep regions

Each region has one clock and contains no synchronizer. All its inputs come from flops, synchronizers or ports of that clock, and the main logic and the copy use the same synchronized value. `TC_DCLS_STRUCT` proves this on the netlist of values 1 and 2: it follows every input of `m_ospi_dcls_serial`, `m_ospi_dcls_axi` and `m_ospi_dcls_apb` back to its flops and ports, and lists the clock of every flop inside.

## Integration

- `o_safety_alarm_p` and `o_safety_alarm_n` are flops of `i_clk_apb`. A receiver with another clock synchronizes both rails and accepts unequal delays: equal rails for a few cycles are not yet a fault.
- `o_rst_n_apb_mon`, `o_rst_n_axi_mon` and `o_rst_n_serial_mon` belong to their own clock domains. The reset monitor treats them as asynchronous.
- The SDC needs `OSPI_ASIL_TARGET`; it then creates the clock of the second inverted strobe and bounds its paths.

## Evidence

The benches replace the library synchronizer by a model with random extra delay (`cdc_jitter_cells.sv`) in `TC_TOP_XIP_CDC` and `TC_TOP_CTRL_CDC`, which run with values 1 and 2 without a false alarm. A commercial CDC tool still has to confirm the list.
