# OSPI synthesis report, 2026-12-29

Pre-layout estimate of the nine builds with `PARA_ASIL_TARGET` 2, after the comparison of the held APB address was added (commit `06a7d34`). Method, library and limits are those of [the report of 2026-12-27](SYN_REPORT_2026-12-27.md). The builds with value 0 and 1 do not contain the changed module, so their results there stay valid. This is not a sign-off. Specification 1.7 changed value 2 again: see [the report of 2026-12-30](SYN_REPORT_2026-12-30.md).

**Verdict: PASS.** The worst path is 1318 ps of 1667 ps. The longest path has 17 cells; the limit is 17.

| Mode | Value | Configuration | Worst delay | Most cells on a path | Flops | Cells | Area (µm²) |
|---|---|---|---|---|---|---|---|
| 2 | 2 | Default | 1209 ps | 15 | 10 289 | 46 480 | 200 139 |
| 2 | 2 | XIP window 16 MiB | 1239 ps | 15 | 12 666 | 58 118 | 251 656 |
| 2 | 2 | Largest | 1318 ps | 17 | 23 189 | 110 566 | 452 248 |
| 1 | 2 | Default | 1303 ps | 15 | 8 675 | 38 692 | 169 542 |
| 1 | 2 | XIP window 16 MiB | 1181 ps | 15 | 11 052 | 50 288 | 221 096 |
| 1 | 2 | Largest | 1214 ps | 17 | 21 466 | 102 172 | 419 784 |
| 0 | 2 | Default | 1179 ps | 16 | 8 626 | 37 249 | 165 738 |
| 0 | 2 | XIP window 16 MiB | 1255 ps | 15 | 11 004 | 48 758 | 217 043 |
| 0 | 2 | Largest | 1186 ps | 16 | 21 418 | 100 836 | 416 317 |
