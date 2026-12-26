# RDC analysis of the safety section of m_ospi, 2026-12-26

Manual analysis of what `PARA_ASIL_TARGET` 1 and 2 add. No RDC tool was run and this is not a sign-off. The decisions G-01 to G-07 of the [report of 2026-12-24](RDC_REPORT_2026-12-24.md) stay valid.

| Id | Subject | Structure | Assessment |
|---|---|---|---|
| H-01 | Reset of each lockstep copy (`o_rst_n_copy` of `m_ospi_dcls_cmp`) | Two flops of the region's clock with the reset of that domain. Asserted at once, released two cycles after the main logic. `u_dont_touch_scan_rst_copy` selects `i_rst_n_scan` in scan mode | Same source as the domain reset, so main logic and copy enter reset together. The compare is off until the copy is released |
| H-02 | Reset observation outputs | Direct copies of the three synchronized resets | They leave the IP; the SoC monitor treats them as asynchronous |
| H-03 | Fail-stop flags `reg_fail_*` | Set by a fault, cleared only by the reset of their domain | By design (specification section 12, ERR-012). After a reset of one domain alone the flags of the other domains keep the IP in fail-stop. This is one more reason to assert all three resets together (G-06) |
| H-04 | Alarm latches and acknowledge | One latch per domain, acknowledge from APB | A reset of all domains clears both sides. A reset of one domain alone can lose or repeat an alarm bit, but not a fail-stop |
| H-05 | Second strobe capture | Asynchronous clear by the capture enable of the engine | As the strobe reset of the report of 2026-12-24; both captures use the same enable |
| H-06 | APB transfer that starts in reset, value 2 | The code check needs one cycle after the reset release (`reg_apb_seen`) before the decode sees the transfer | Checked at 8 distances from the release in TEST-029 |

No new reset enters the IP. The clock and reset monitors are duties of the SoC (specification section 18.3).
