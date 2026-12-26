# ospi_controller - Bug Report - rtl_change

| Item | Value |
|---|---|
| Document | `bug_report/vlsit_ospi_controller_rtl_change.md` |
| IP | ospi_controller |
| Top module and RTL baseline | <top module, commit or hash> |
| Version | 1 |
| Date | 2026-12-26 |
| Author | <name, or AI agent and model version> |
| Evidence documents | <review report, run records, specification> |

**How to read this report.** It holds the bugs found by the step `rtl_change`. Each bug has one table and appears in no other step report. The overall report in the `spec/` folder lists the bugs of all steps with their history. The author fills the analysis rows, writes `Pending` in `Engineer Confirmation` and leaves `Engineer`, `Date` and `Resolution` empty; only the engineer who decides fills them.

Allowed `Engineer Confirmation` values: `Pending` (author), `Fix RTL`, `Fix SDC`, `Fix setup`, `Update document`, `Waive`, `Need more info`.

Allowed `Classification` values: `RTL defect`, `Specification defect`, `Specification ambiguity`, `Constraint defect`, `Testbench defect`, `Tool or flow issue`, `Not a defect`.

Allowed `Status` values: `Open`, `Fixed - awaiting regression`, `Closed`.

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 0 |
| Critical | 0 |
| High | 0 |
| Medium | 0 |
| Low | 0 |
| Pending confirmation | 0 |
| Engineer confirmed | 0 |
| Closed | 0 |

## 3. Bugs

No bug found.

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the run IDs of the test failing before and passing after the fix.
- `Fix SDC`, `Fix setup`: the bug closes when the Resolution names the commit and the run or report that is clean after the change.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Waive`: the bug closes when the Resolution names the waiver ID with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
