# Verification plan of m_ospi

The testcases, their requirements and the pass criteria are in section 15.1 of `spec/VLSIT_OSPI_CONTROLLER_HDS.md`. This file says how they are run.

| Suite | Script | Scope |
|---|---|---|
| Specification tests TEST-001 to TEST-021 and TEST-023 to TEST-032 | `verification/tests/run_req_tests.sh -m <mode> -a <target>` | Five configurations (`def`, `wide`, `max`, `min`, `noxip`) with different widths, depths, chip selects and clock sets, for each `PARA_SPI_MODE` and `PARA_ASIL_TARGET` |
| Tests of the inherited bug fixes | `verification/tests/run_bug_tests.sh -m <mode> -a <target>` | Engine, target, FIFO and top benches, structural checks, `TC_DCLS_STRUCT` for target 1 and 2, `TC_FIFO_PTR` for target 2, `TC_TIMING_600` |
| Comparison with version 1.0 | `verification/tests/run_req_tests.sh -m <mode> -a 0 -x <RTL folder of version 1.0>` | Both designs get the same inputs; every output is compared in every cycle |

TEST-022 is not a separate run: it is TEST-001 to TEST-020 with target 1 and 2, where any alarm fails the run.

| Build | Tests that do not run | Reason |
|---|---|---|
| `PARA_SPI_MODE = 1` | TEST-017, 018, 019 | The octal formats are not built; TEST-020 checks that they are refused |
| `PARA_SPI_MODE = 0` | TEST-007, 017, 018, 019 | Only 1-1-1 is built; TEST-020 checks that the others are refused |
| `PARA_ASIL_TARGET = 0` | TEST-023 to 032, `TC_DCLS_STRUCT` | No safety mechanism is built |
| `PARA_ASIL_TARGET = 0` or `1` | TEST-030, TEST-032, `TC_FIFO_PTR` | The pad monitor and the FIFO pointer checks belong to target 2 |

The parts of other tests that use formats outside the build are skipped by the bench. The three engine tests `TC_WRITE_MODES`, `TC_PHASE_EDGE` and `TC_CS_GLITCH` run only their 1-1-1 part with `PARA_SPI_MODE = 0`.

| Bench part | File |
|---|---|
| Flash model, up to 8D-8D-8D with strobe | `verification/models/nor_flash_model.sv` |
| Generic serial device | `verification/env/ospi_dev_bfm.sv` |
| Protocol and output-eye checkers, counters | `verification/env/ospi_checkers.sv` |
| CRC-8 of the bus ports | `verification/env/ospi_bus_code.sv` |
| Expected flash content, register map and pad role | `verification/models/ospi_ref_model.sv` |
| External SPI controller for the target role | `verification/models/ospi_host_bfm.svh` |
| DUT instance, bus tasks, coverage | `verification/env/tb_ospi_env.svh` |

## Independent models

[model_register.json](model_register.json) lists the models, the specification sections they come from and the function each one judges. No model contains RTL or reads a signal inside the design. The side-by-side run with an older RTL is a regression check only.

The bench still looks inside the design at five places. None of them supplies an expected value to a model.

| Place | Use |
|---|---|
| TEST-011, `u_arb` ports | White-box check that the arbiter alternates when both requests wait. The pins cannot show this: a copy with fixed XIP priority was found by this check only |
| TEST-016, target clocks | Counts edges; the expected number and polarity come from the host |
| TEST-023 to TEST-030 and TEST-032, `force`; TEST-031, `force` for the dead checks only | Fault injection |
| FIFO enables, target 2 | Checks the rule that no FIFO side is used in two consecutive cycles |
| TEST-025, TEST-028, TEST-030, alarm nets | Observes one alarm against a constant |

The reference model predicts the pad role from the APB, AXI and chip select pins. Right after a transfer the pins do not show whether the IP is still busy; the role is then not used until the next clear write. Each log prints how many writes were predicted.

Seeds are fixed per run and printed; `-s <offset>` gives another random set.

## Not planned here

Gate-level simulation with delays, formal proofs, commercial CDC/RDC runs, and tests with a vendor model or real flash.
