# OSPI synthesis report, 2026-12-31

Pre-layout estimate of the nine builds with `PARA_ASIL_TARGET` 2 on the RTL of specification 1.8. Method, library and limits are those of [the report of 2026-12-27](SYN_REPORT_2026-12-27.md). The logic of values 0 and 1 is formally equivalent to version 1.7, so their results there stay valid. This is not a sign-off.

**Verdict: PASS.** The worst path is 1418 ps of 1667 ps. The longest path has 17 cells; the limit is 17, so there is no margin in depth.

| Mode | Value | Configuration | Worst delay | Most cells on a path | Flops | Cells | Area (µm²) | Area against version 1.7 |
|---|---|---|---|---|---|---|---|---|
| 2 | 2 | Default | 1264 ps | 15 | 11 327 | 49 932 | 217 078 | +1.3 % |
| 2 | 2 | XIP window 16 MiB | 1418 ps | 16 | 13 691 | 61 448 | 268 299 | +0.8 % |
| 2 | 2 | Largest | 1391 ps | 17 | 24 242 | 113 745 | 469 017 | +0.7 % |
| 1 | 2 | Default | 1235 ps | 15 | 9 713 | 41 969 | 186 326 | +1.4 % |
| 1 | 2 | XIP window 16 MiB | 1280 ps | 15 | 12 077 | 53 617 | 237 700 | +1.1 % |
| 1 | 2 | Largest | 1211 ps | 15 | 22 519 | 105 501 | 437 212 | +0.7 % |
| 0 | 2 | Default | 1289 ps | 15 | 9 664 | 40 642 | 182 574 | +1.5 % |
| 0 | 2 | XIP window 16 MiB | 1254 ps | 15 | 12 028 | 52 203 | 234 006 | +1.1 % |
| 0 | 2 | Largest | 1353 ps | 17 | 22 471 | 104 211 | 433 399 | +0.8 % |
