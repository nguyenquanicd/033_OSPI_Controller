# Verification plan of m_ospi

The testcases, their requirements and the pass criteria are in section 15.1 of `spec/VLSIT_OSPI_CONTROLLER_HDS.md`. This file says how they are run.

| Suite | Script | Scope |
|---|---|---|
| Specification tests TEST-001 to TEST-020 | `verification/tests/run_req_tests.sh -m <mode>` | Five configurations (`def`, `wide`, `max`, `min`, `noxip`) with different widths, depths, chip selects and clock sets, for each `PARA_SPI_MODE` |
| Tests of the inherited bug fixes | `verification/tests/run_bug_tests.sh -m <mode>` | Engine, target, FIFO and top benches, structural checks, `TC_TIMING_600` |

| Build | Tests that do not run | Reason |
|---|---|---|
| `PARA_SPI_MODE = 1` | TEST-017, 018, 019 | The octal formats are not built; TEST-020 checks that they are refused |
| `PARA_SPI_MODE = 0` | TEST-007, 017, 018, 019 | Only 1-1-1 is built; TEST-020 checks that the others are refused |

The parts of other tests that use formats outside the build are skipped by the bench. The three engine tests `TC_WRITE_MODES`, `TC_PHASE_EDGE` and `TC_CS_GLITCH` run only their 1-1-1 part with `PARA_SPI_MODE = 0`.

| Bench part | File |
|---|---|
| Flash model, up to 8D-8D-8D with strobe | `verification/models/nor_flash_model.sv` |
| Generic serial device | `verification/env/ospi_dev_bfm.sv` |
| Protocol and output-eye checkers, counters | `verification/env/ospi_checkers.sv` |
| Bus tasks, reference memory, coverage | `verification/env/tb_ospi_env.svh` |

Seeds are fixed per run and printed; `-s <offset>` gives another random set.

## Not planned here

Code coverage, gate-level simulation, formal proofs, commercial CDC/RDC runs, and tests with a vendor model or real flash.
