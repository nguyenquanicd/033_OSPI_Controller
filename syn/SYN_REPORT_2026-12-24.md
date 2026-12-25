# OSPI synthesis report, 2026-12-24

Pre-layout estimate of `m_ospi` with the files in this folder. It is not a sign-off: there is no wire load, clock tree, process corner or scan insertion.

| Item | Value |
|---|---|
| Sources | `rtl/filelist.f` with `VLSIT_SYNTHESIS` |
| Tools | Yosys with the slang plugin (OSS CAD Suite); timing by `syn/sta.py` |
| Library | FreePDK45 `gscl45nm.lib`, 1.1 V |
| Limits | 1667 ps (600 MHz) and 15 cells per path, buffers included |

```sh
sh syn/run_syn.sh def syn/work/m2_def -m 2     # def, xip or max; -m 0, 1 or 2
sh verification/tests/run_bug_tests.sh -m 2 TC_TIMING_600
```

## Results

Worst path over all clocks, inputs and outputs. No end point is over a limit.
Values of 2026-12-25, with the fixes of OBUG-001 and OBUG-002; they add two flops.

| `PARA_SPI_MODE` | Configuration | Worst delay | Most cells on a path | Flops | Cells | Area (µm²) |
|---|---|---|---|---|---|---|
| 2 | Default | 1220 ps | 13 | 4 850 | 23 651 | 93 088 |
| 2 | XIP window 16 MiB | 1201 ps | 13 | 6 465 | 30 934 | 123 236 |
| 2 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1221 ps | 13 | 14 984 | 74 132 | 285 712 |
| 1 | Default | 1181 ps | 14 | 4 084 | 19 840 | 78 421 |
| 1 | XIP window 16 MiB | 1056 ps | 13 | 5 699 | 27 032 | 108 431 |
| 1 | Largest | 1190 ps | 13 | 14 188 | 70 009 | 270 882 |
| 0 | Default | 1111 ps | 13 | 4 071 | 19 214 | 76 721 |
| 0 | XIP window 16 MiB | 1241 ps | 12 | 5 686 | 26 633 | 107 302 |
| 0 | Largest | 1251 ps | 14 | 14 175 | 69 612 | 269 823 |

Area is the sum of cell areas with the buffers `sta.py` inserts. The 8D engine and the strobe capture cost about 15 000 µm². The SPI build is only 2 % smaller than the QSPI build, because FIFOs, CSR and clock crossings are the same.

The two strobe edges and the external target clock have no frequency target here. Power is not estimated.
