# CDC analysis of m_ospi, 2026-12-24

Manual analysis of the RTL. No CDC tool was run and this is not a sign-off.

## Inherited crossings

The crossings between APB, AXI, serial and target clocks use the same structures as 017_QSPI_Controller: mailboxes, dual-clock FIFOs, event synchronizers and library two-flop cells. That IP has a CDC review of 2026-12-23 with 23 crossings, X-01 to X-23. Two things changed here: the command bundle and the XIP profile bundle are wider, and both still cross as one mailbox word. `TC_TOP_XIP_CDC` and `TC_TOP_CTRL_CDC` run them with a synchronizer model that adds jitter.

The two findings of that review are inherited. The engineer decided them for this IP on 2026-12-24, as for the QSPI IP:

| Finding | Decision | The waiver ends when |
|---|---|---|
| F-01 One source goes through two synchronisers in the same domain | Waive | New logic combines both copies in one decision |
| F-02 The target frame start relies on the CS-to-SCLK time | Waive | The external controller cannot keep the time of specification section 6.6 (three `i_clk_apb` cycles plus the flop resolution time) |

## New domain: data strobe (`PARA_SPI_MODE = 2`)

| Id | Signal | From → to | Mechanism | Why it is safe |
|---|---|---|---|---|
| D-01 | `reg_wr_gray` (5 bits) | `i_spi_dqs` falling → `i_clk_serial` | Gray code and `VLSIT_CELL_SYNC_2FF_RN` per bit | One bit changes per strobe period; the source is a flop |
| D-02 | `reg_mem` (16 × 16 bits) | `i_spi_dqs` falling → `i_clk_serial` | Data qualified by D-01 | An entry is read at least two serial clocks after it was written, and it is not overwritten before it is read: at most 16 pairs are outstanding |
| D-03 | `reg_cap_en` as reset | `i_clk_serial` → strobe domain | Asynchronous reset from a flop | It is released in the first dummy cycle, while the strobe rests, and asserted after the last pair or after an abort |

**Overflow bound of D-02.** A new read cycle starts only with at most 13 unread pairs counted by a flop. The counter is one cycle late, which adds at most one cycle; the buffer holds 16.

**Conditions on the SoC.**

1. `i_spi_dqs` is LOW while no device drives it (pad pull-down).
2. No strobe edge comes before the first data pair. A device with a strobe preamble breaks D-03 and the data order.
3. Each strobe edge lies in the middle of the data eye at the block pins.
4. After an abort, a late strobe pulse of the flash must end before the next 8D read leaves its first dummy cycle. CS high time and the command phase normally cover this.

Condition 2 is checked only by the flash model of the test bench, not by hardware.
