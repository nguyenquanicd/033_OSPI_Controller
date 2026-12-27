# OSPI synthesis report, 2026-12-27

Pre-layout estimate of `m_ospi` after its logic moved from the top module into child modules (specification 1.5). It replaces the numbers of [the report of 2026-12-26](SYN_REPORT_2026-12-26.md). It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

| Item | Value |
|---|---|
| Sources | `rtl/filelist.f` with `VLSIT_SYNTHESIS` |
| Tools | Yosys with the slang plugin (OSS CAD Suite); timing by `syn/sta.py`; mapping unchanged since 2026-12-26 |
| Library | FreePDK45 `gscl45nm.lib`, 1.1 V |
| Limits | 1667 ps (600 MHz) and 17 cells per path, buffers included. The designer changed the limit of cells from 15 to 17 on 2026-12-27 |

```sh
sh syn/run_syn.sh def syn/work/m2_a1_def -m 2 -a 1     # def, xip or max; -m 0, 1 or 2; -a 0, 1 or 2
```

## Verdict

- **Delay: met in all 27 builds.** The worst path is 1301 ps of 1667 ps; it was 1476 ps.
- **Depth: met in all 27 builds.** The longest paths have 17 cells, which is the limit; there is no margin in the largest configuration of mode 2 with value 2 and of mode 1 with value 1.
- **Area:** within 0.7 % of the values before in every build.

## Results

Worst path over all clocks, inputs and outputs. Values in parentheses are those of 2026-12-26 or the change against them. The largest configuration has XIP, AXI address 64 / data 128 / ID 16, 16 chip selects and FIFO depth 64.

| Mode | Value | Configuration | Worst delay | Most cells on a path | End points with 16 or 17 cells | Flops | Cells | Area (µm²) | Area to value 0 |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 0 | Default | 1194 ps (1228) | 14 (13) | 0 (0) | 4 935 | 24 210 | 94 984 (-0.10 %) | - |
| 2 | 0 | XIP window 16 MiB | 1204 ps (1315) | 13 (13) | 0 (0) | 6 551 | 31 334 | 124 797 (-0.57 %) | - |
| 2 | 0 | Largest | 1213 ps (1263) | 13 (15) | 0 (0) | 15 070 | 74 655 | 287 537 (+0.06 %) | - |
| 2 | 1 | Default | 1259 ps (1244) | 15 (15) | 0 (0) | 7 904 | 40 116 | 164 153 (-0.15 %) | +73 % |
| 2 | 1 | XIP window 16 MiB | 1259 ps (1251) | 15 (15) | 0 (0) | 10 145 | 51 383 | 213 666 (-0.01 %) | +71 % |
| 2 | 1 | Largest | 1296 ps (1476) | 16 (17) | 4 (68) | 19 974 | 101 207 | 400 829 (-0.29 %) | +39 % |
| 2 | 2 | Default | 1256 ps (1246) | 16 (15) | 1 (0) | 10 288 | 46 436 | 200 056 (+0.09 %) | +111 % |
| 2 | 2 | XIP window 16 MiB | 1223 ps (1258) | 16 (15) | 1 (0) | 12 665 | 58 039 | 251 562 (-0.12 %) | +102 % |
| 2 | 2 | Largest | 1301 ps (1360) | 17 (17) | 6 (6) | 23 188 | 110 380 | 451 680 (-0.11 %) | +57 % |
| 1 | 0 | Default | 1084 ps (1055) | 12 (12) | 0 (0) | 4 167 | 20 342 | 80 287 (-0.03 %) | - |
| 1 | 0 | XIP window 16 MiB | 1108 ps (1116) | 13 (13) | 0 (0) | 5 783 | 27 397 | 109 928 (-0.16 %) | - |
| 1 | 0 | Largest | 1119 ps (1060) | 13 (13) | 0 (0) | 14 272 | 70 395 | 272 492 (-0.03 %) | - |
| 1 | 1 | Default | 1253 ps (1169) | 15 (15) | 0 (0) | 6 309 | 32 406 | 133 872 (-0.13 %) | +67 % |
| 1 | 1 | XIP window 16 MiB | 1161 ps (1149) | 15 (15) | 0 (0) | 8 549 | 43 566 | 182 968 (-0.19 %) | +66 % |
| 1 | 1 | Largest | 1166 ps (1270) | 17 (16) | 22 (2) | 18 284 | 92 988 | 369 438 (+0.02 %) | +36 % |
| 1 | 2 | Default | 1155 ps (1234) | 16 (15) | 1 (0) | 8 674 | 38 734 | 169 647 (+0.22 %) | +111 % |
| 1 | 2 | XIP window 16 MiB | 1257 ps (1279) | 16 (16) | 1 (1) | 11 051 | 50 270 | 220 961 (-0.01 %) | +101 % |
| 1 | 2 | Largest | 1216 ps (1240) | 16 (16) | 3 (2) | 21 465 | 102 099 | 419 455 (-0.12 %) | +54 % |
| 0 | 0 | Default | 1055 ps (1037) | 12 (12) | 0 (0) | 4 154 | 19 581 | 78 411 (-0.14 %) | - |
| 0 | 0 | XIP window 16 MiB | 1147 ps (1369) | 14 (14) | 0 (0) | 5 770 | 26 721 | 108 240 (-0.64 %) | - |
| 0 | 0 | Largest | 1208 ps (1096) | 13 (13) | 0 (0) | 14 259 | 69 738 | 270 795 (-0.02 %) | - |
| 0 | 1 | Default | 1172 ps (1208) | 16 (15) | 1 (0) | 6 262 | 31 094 | 130 305 (+0.08 %) | +66 % |
| 0 | 1 | XIP window 16 MiB | 1244 ps (1239) | 15 (16) | 0 (1) | 8 503 | 42 166 | 179 335 (+0.13 %) | +66 % |
| 0 | 1 | Largest | 1232 ps (1175) | 16 (16) | 2 (3) | 18 240 | 91 429 | 365 571 (+0.04 %) | +35 % |
| 0 | 2 | Default | 1195 ps (1163) | 16 (17) | 1 (2) | 8 624 | 37 272 | 165 743 (-0.07 %) | +111 % |
| 0 | 2 | XIP window 16 MiB | 1283 ps (1205) | 15 (17) | 0 (1) | 11 003 | 48 763 | 216 868 (-0.12 %) | +100 % |
| 0 | 2 | Largest | 1221 ps (1187) | 16 (16) | 2 (3) | 21 417 | 100 751 | 416 051 (-0.08 %) | +54 % |

## Paths of 16 and 17 cells

These paths are inside the limit. They are listed because they are the longest ones: 12 builds have them, 10 had them on 2026-12-26.

| Mode | Value | Configuration | Signals |
|---|---|---|---|
| 2 | 1 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_rx_fifo.u_afifo_rd.o_rd_gray`, `u_tgt_rx_fifo.u_afifo_rd.reg_rbin` |
| 2 | 2 | Default | `gen_asil_d.u_dcls_apb.u_dcls_cmp.reg_diff` |
| 2 | 2 | XIP window 16 MiB | `gen_asil_d.u_dcls_apb.u_dcls_cmp.reg_diff` |
| 2 | 2 | Largest | `gen_dcls_serial.u_dcls_serial.u_ctrl_core.gen_ddr.u_ddr_engine.reg_data_cycles`, `u_ctrl_core.gen_ddr.u_ddr_engine.reg_data_cycles`, `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_rx_fifo.u_afifo_rd.o_rd_gray`, `u_tgt_rx_fifo.u_afifo_rd.reg_rbin` |
| 1 | 1 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_rx_fifo.u_afifo_rd.o_rd_gray`, `u_tgt_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_tx_fifo.u_mem.reg_mem[15]` |
| 1 | 2 | Default | `gen_asil_d.u_dcls_apb.u_dcls_cmp.reg_diff` |
| 1 | 2 | XIP window 16 MiB | `gen_asil_d.u_dcls_apb.u_dcls_cmp.reg_diff` |
| 1 | 2 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_tx_fifo.u_afifo_rd.i_wr_gray` |
| 0 | 1 | Default | `gen_dcls_serial.u_dcls_serial.u_ctrl_core.u_controller_engine.reg_has_data` |
| 0 | 1 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin` |
| 0 | 2 | Default | `gen_asil_d.u_dcls_apb.u_dcls_cmp.reg_diff` |
| 0 | 2 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin` |

The logic between the flops is formally the same as before ([lint report](../lint/LINT_REPORT_2026-12-27.md)). The script flattens the design before it maps, so the hierarchy itself adds no cells. The mapping of this tool changes with every netlist, and the longest paths of many builds are at 14 to 16 cells, so a build can gain or lose such a path without a change of the logic.

Two groups come back in several builds and are the first candidates for one more pipeline flop if a target process needs it:

- the compare of the APB lockstep region, `u_dcls_apb.u_dcls_cmp.reg_diff`, with value 2;
- the read pointer of the controller RX FIFO, `u_ctrl_rx_fifo.u_afifo_rd`, in the largest configuration.

## Notes

- For values 1 and 2 `run_syn.sh` keeps the flops of the second capture, so that the tool cannot merge them with the first one. A product flow needs the same constraint.
- Area is the sum of cell areas with the buffers `sta.py` inserts.
- The FMEDA uses sizes measured block by block. They are larger than the sizes here, because the tool cannot optimise across blocks.
- The two strobe edges and the external target clock have no frequency target here. Power is not estimated.
