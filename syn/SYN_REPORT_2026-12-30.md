# OSPI synthesis report, 2026-12-30

Pre-layout estimate of the nine builds with `PARA_ASIL_TARGET` 2 on the RTL of specification 1.7 (commit `532a142`). Method, library and limits are those of [the report of 2026-12-27](SYN_REPORT_2026-12-27.md). The logic of values 0 and 1 is formally equivalent to version 1.6, so their results there stay valid. This is not a sign-off. Specification 1.8 changed value 2 again: see [the report of 2026-12-31](SYN_REPORT_2026-12-31.md).

**Verdict: PASS.** The worst path is 1463 ps of 1667 ps. The longest path has 17 cells; the limit is 17, so there is no margin in depth.

| Mode | Value | Configuration | Worst delay | Most cells on a path | Flops | Cells | Area (µm²) |
|---|---|---|---|---|---|---|---|
| 2 | 2 | Default | 1343 ps | 15 | 11 190 | 49 362 | 214 376 |
| 2 | 2 | XIP window 16 MiB | 1272 ps | 15 | 13 569 | 61 033 | 266 043 |
| 2 | 2 | Largest | 1372 ps | 17 | 24 092 | 113 315 | 465 950 |
| 1 | 2 | Default | 1266 ps | 16 | 9 575 | 41 481 | 183 762 |
| 1 | 2 | XIP window 16 MiB | 1320 ps | 15 | 11 955 | 53 082 | 235 213 |
| 1 | 2 | Largest | 1463 ps | 17 | 22 369 | 104 898 | 434 201 |
| 0 | 2 | Default | 1258 ps | 15 | 9 527 | 40 025 | 179 907 |
| 0 | 2 | XIP window 16 MiB | 1316 ps | 15 | 11 906 | 51 640 | 231 544 |
| 0 | 2 | Largest | 1353 ps | 16 | 22 321 | 103 367 | 430 038 |
