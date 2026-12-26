# OSPI synthesis report, 2026-12-26

Pre-layout estimate of `m_ospi` with the files in this folder, for each `PARA_SPI_MODE` and `PARA_ASIL_TARGET`. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

| Item | Value |
|---|---|
| Sources | `rtl/filelist.f` with `VLSIT_SYNTHESIS` |
| Tools | Yosys with the slang plugin (OSS CAD Suite); timing by `syn/sta.py` |
| Library | FreePDK45 `gscl45nm.lib`, 1.1 V |
| Limits | 1667 ps (600 MHz) and 15 cells per path, buffers included |

```sh
sh syn/run_syn.sh def syn/work/m2_a1_def -m 2 -a 1     # def, xip or max; -m 0, 1 or 2; -a 0, 1 or 2
sh verification/tests/run_bug_tests.sh -m 2 -a 1 TC_TIMING_600
```

## Verdict

- **Delay: met in all 27 builds.** The worst path is 1476 ps of 1667 ps.
- **Depth: not met in 10 of 27 builds.** They have paths of 16 or 17 cells. `TC_TIMING_600` fails for the modes and values of these builds.

## Results

Worst path over all clocks, inputs and outputs. The largest configuration has XIP, AXI address 64 / data 128 / ID 16, 16 chip selects and FIFO depth 64.

| Mode | Value | Configuration | Worst delay | Most cells on a path | End points over 15 cells | Flops | Cells | Area (µm²) | Area to value 0 |
|---|---|---|---|---|---|---|---|---|---|
| 2 | 0 | Default | 1228 ps | 13 | 0 | 4 935 | 24 268 | 95 083 | - |
| 2 | 0 | XIP window 16 MiB | 1315 ps | 13 | 0 | 6 551 | 31 603 | 125 512 | - |
| 2 | 0 | Largest | 1263 ps | 15 | 0 | 15 070 | 74 655 | 287 353 | - |
| 2 | 1 | Default | 1244 ps | 15 | 0 | 7 904 | 40 278 | 164 404 | +73 % |
| 2 | 1 | XIP window 16 MiB | 1251 ps | 15 | 0 | 10 145 | 51 393 | 213 684 | +70 % |
| 2 | 1 | Largest | 1476 ps | **17** | 68 | 19 978 | 101 647 | 402 000 | +40 % |
| 2 | 2 | Default | 1246 ps | 15 | 0 | 10 287 | 46 448 | 199 877 | +110 % |
| 2 | 2 | XIP window 16 MiB | 1258 ps | 15 | 0 | 12 665 | 58 236 | 251 853 | +101 % |
| 2 | 2 | Largest | 1360 ps | **17** | 6 | 23 188 | 110 633 | 452 161 | +57 % |
| 1 | 0 | Default | 1055 ps | 12 | 0 | 4 167 | 20 383 | 80 313 | - |
| 1 | 0 | XIP window 16 MiB | 1116 ps | 13 | 0 | 5 783 | 27 452 | 110 107 | - |
| 1 | 0 | Largest | 1060 ps | 13 | 0 | 14 272 | 70 451 | 272 576 | - |
| 1 | 1 | Default | 1169 ps | 15 | 0 | 6 308 | 32 454 | 134 047 | +67 % |
| 1 | 1 | XIP window 16 MiB | 1149 ps | 15 | 0 | 8 549 | 43 678 | 183 317 | +66 % |
| 1 | 1 | Largest | 1270 ps | **16** | 2 | 18 284 | 92 928 | 369 370 | +36 % |
| 1 | 2 | Default | 1234 ps | 15 | 0 | 8 674 | 38 582 | 169 267 | +111 % |
| 1 | 2 | XIP window 16 MiB | 1279 ps | **16** | 1 | 11 051 | 50 177 | 220 987 | +101 % |
| 1 | 2 | Largest | 1240 ps | **16** | 2 | 21 465 | 102 222 | 419 947 | +54 % |
| 0 | 0 | Default | 1037 ps | 12 | 0 | 4 154 | 19 658 | 78 520 | - |
| 0 | 0 | XIP window 16 MiB | 1369 ps | 14 | 0 | 5 770 | 26 979 | 108 932 | - |
| 0 | 0 | Largest | 1096 ps | 13 | 0 | 14 259 | 69 769 | 270 839 | - |
| 0 | 1 | Default | 1208 ps | 15 | 0 | 6 263 | 30 982 | 130 196 | +66 % |
| 0 | 1 | XIP window 16 MiB | 1239 ps | **16** | 1 | 8 504 | 42 094 | 179 101 | +64 % |
| 0 | 1 | Largest | 1175 ps | **16** | 3 | 18 239 | 91 399 | 365 440 | +35 % |
| 0 | 2 | Default | 1163 ps | **17** | 2 | 8 625 | 37 359 | 165 852 | +111 % |
| 0 | 2 | XIP window 16 MiB | 1205 ps | **17** | 1 | 11 002 | 48 849 | 217 119 | +99 % |
| 0 | 2 | Largest | 1187 ps | **16** | 3 | 21 418 | 101 008 | 416 367 | +54 % |

## Paths over 15 cells

| Mode | Value | Configuration | Signals |
|---|---|---|---|
| 2 | 1 | Largest | `u_cdc.u_xip_rsp_fifo.u_mem.reg_mem`, `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_tx_fifo.u_afifo_rd.i_wr_gray`, `u_wdt_axi.reg_cnt_high`, ... |
| 2 | 2 | Largest | `gen_dcls_serial.u_dcls_serial.u_ctrl_core.gen_ddr.u_ddr_engine.reg_data_cycles`, `u_ctrl_core.gen_ddr.u_ddr_engine.reg_data_cycles`, `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_tgt_rx_fifo.u_afifo_rd.o_rd_gray`, `u_tgt_rx_fifo.u_afifo_rd.reg_rbin` |
| 1 | 1 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin` |
| 1 | 2 | XIP window 16 MiB | `u_wdt_axi.reg_cnt_mid` |
| 1 | 2 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin` |
| 0 | 1 | XIP window 16 MiB | `gen_dcls_serial.u_dcls_serial.i_main_out` |
| 0 | 1 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_edc_rx_chk.reg_seq` |
| 0 | 2 | Default | `u_ctrl_core.u_controller_engine.reg_has_data`, `u_ctrl_core.u_controller_engine.reg_units_left_m1` |
| 0 | 2 | XIP window 16 MiB | `u_wdt_axi.reg_cnt_high` |
| 0 | 2 | Largest | `u_ctrl_rx_fifo.u_afifo_rd.o_rd_gray`, `u_ctrl_rx_fifo.u_afifo_rd.reg_rbin`, `u_wdt_axi.reg_cnt_high` |

The function is not affected, and the delay leaves at least 191 ps. The depth limit is a design rule of this IP. The signals change from build to build, because the mapping of this tool changes with every netlist: a mapping with other settings gave the same end points for the largest configuration of mode 2 and value 2. A production synthesis with timing constraints may solve them; if not, the counters and FIFO flags named above need one more pipeline flop.

## Notes

- `run_syn.sh` now selects the target with `-a`. For values 1 and 2 it keeps the flops of the second capture, so that the tool cannot merge them with the first one. A product flow needs the same constraint. The mapping steps changed as well; values of [the report of 2026-12-24](SYN_REPORT_2026-12-24.md) are not directly comparable.
- Area is the sum of cell areas with the buffers `sta.py` inserts.
- The FMEDA uses sizes measured block by block. They are larger than the sizes here, because the tool cannot optimise across blocks.
- The two strobe edges and the external target clock have no frequency target here. Power is not estimated.
