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
| 2 | Default | 1239 ps | 14 | 4 848 | 23 794 | 93 188 |
| 2 | XIP window 16 MiB | 1159 ps | 14 | 6 463 | 30 891 | 123 035 |
| 2 | Largest: XIP, AXI address 64 / data 128 / ID 16, 16 chip selects, FIFO depth 64 | 1373 ps | 13 | 14 982 | 74 512 | 286 536 |
| 1 | Default | 1193 ps | 14 | 4 082 | 19 825 | 78 335 |
| 1 | XIP window 16 MiB | 1136 ps | 13 | 5 697 | 26 956 | 108 292 |
| 1 | Largest | 1102 ps | 13 | 14 186 | 70 030 | 270 842 |
| 0 | Default | 1020 ps | 13 | 4 069 | 19 114 | 76 620 |
| 0 | XIP window 16 MiB | 1297 ps | 13 | 5 684 | 26 583 | 107 217 |
| 0 | Largest | 1097 ps | 13 | 14 173 | 69 272 | 268 931 |

Area is the sum of cell areas with the buffers `sta.py` inserts. The 8D engine and the strobe capture cost about 15 000 µm². The SPI build is only 2 % smaller than the QSPI build, because FIFOs, CSR and clock crossings are the same.

The two strobe edges and the external target clock have no frequency target here. Power is not estimated.
