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

| `PARA_SPI_MODE` | Configuration | Worst delay | Most cells on a path | Flops | Cells | Area (µm²) |
|---|---|---|---|---|---|---|
| 2 | Default | 1137 ps | 13 | 4 848 | 23 765 | 93 186 |
| 2 | XIP window 16 MiB | 1085 ps | 13 | 6 463 | 30 928 | 123 085 |
| 2 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1143 ps | 13 | 14 982 | 74 156 | 285 622 |
| 1 | Default | 1080 ps | 12 | 4 082 | 19 866 | 78 395 |
| 1 | XIP window 16 MiB | 1089 ps | 13 | 5 697 | 27 014 | 108 324 |
| 1 | Largest | 1193 ps | 14 | 14 186 | 70 053 | 270 863 |
| 0 | Default | 1054 ps | 12 | 4 069 | 19 153 | 76 658 |
| 0 | XIP window 16 MiB | 1353 ps | 13 | 5 684 | 26 529 | 107 128 |
| 0 | Largest | 1101 ps | 13 | 14 173 | 69 365 | 269 089 |

Area is the sum of cell areas with the buffers `sta.py` inserts. The 8D engine and the strobe capture cost about 15 000 µm². The SPI build is only 2 % smaller than the QSPI build, because FIFOs, CSR and clock crossings are the same.

The two strobe edges and the external target clock have no frequency target here. Power is not estimated.
