# Verification documents

| File | Content |
|---|---|
| [dv_spec.md](dv_spec.md) | Design verification specification: environment, tests, checks, results and gaps |
| [VERIFICATION_PLAN.md](VERIFICATION_PLAN.md) | Suites, builds, configurations and bench parts |
| [COVERAGE_REPORT_2026-12-31.md](COVERAGE_REPORT_2026-12-31.md) | Code coverage of mode 2 with value 2 on the RTL of version 1.8, with the uncovered points |
| [COVERAGE_REPORT_2026-12-29.md](COVERAGE_REPORT_2026-12-29.md) | The same for version 1.6 |
| [../waves/README.md](../waves/README.md) | Ten waveforms of the tests with the highest risk |
| [model_register.json](model_register.json) | Independent models, what each one judges, open differences |
| [VERIFICATION_REPORT_2026-12-29.md](VERIFICATION_REPORT_2026-12-29.md) | Results on the RTL of specification version 1.5, with the updates for versions 1.6, 1.7 and 1.8 |
| [VERIFICATION_REPORT_2026-12-26.md](VERIFICATION_REPORT_2026-12-26.md) | Results on version 1.1, with `PARA_ASIL_TARGET` |
| [VERIFICATION_REPORT_2026-12-24.md](VERIFICATION_REPORT_2026-12-24.md) | Results on version 1.0 |
| `regression_m<mode>[_a<target>]_<date>[_rec16].txt` | One line per run with its seed |

Run outputs are in `verification/sim/<run>/`. Bug numbers BUG-001 to BUG-050 refer to `017_QSPI_Controller/verification/docs`. Bugs of this IP start at BUG-051, see [the bug report](../../bug_report/vlsit_ospi_controller_verification.md).
