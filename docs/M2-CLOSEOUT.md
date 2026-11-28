# M2 Closeout — Reporting & Observability

**Checkpoint date:** 2026-11-28  
**Branch:** `feature/m2-reporting-observability`  
**State:** M2 implementation, local verification, manual offline HTML inspection, documentation review, and final code-diff review are complete. PR #8 was squash-merged into `main` as commit `227e9d5c1aa5979258ed31ad5d962d90421bc369`.
**Feature-branch base commit:** `0a87e1de41954673f417a031aaed9ed2030033a5` (`feat(reporting): complete M2 reporting and observability`).
**Closeout commit:** `a5781a8` (`feat(m2): finalize reporting and observability`), containing the five source/test follow-up changes and synchronized M2 documentation.

## Outcome

M2 integrates reporting and observability into the Scan and Sync CLI flow without changing the M1 Git safety contract.

- Scan remains offline and read-only.
- Sync remains explicit, fetches the configured remote, and performs verified fast-forward-only updates.
- Both modes produce the same versioned report envelope.
- Latest JSON is required; HTML, history, and logs are optional outputs.
- Output failures remain separate from repository outcomes and are reflected in `OutputWarnings` and the process exit code.

## Report artifacts

Default directories resolve relative to `ProjectRoot`:

- Reports: `<ProjectRoot>/reports`
- History: `<ProjectRoot>/reports/history`
- Logs: `<ProjectRoot>/logs`

Latest artifacts:

- `latest-scan.json` / `latest-sync.json`
- `latest-scan.html` / `latest-sync.html` when HTML is enabled

History artifacts use the pattern:

`gwm-{scan|sync}-{yyyyMMddTHHmmssfff}-{runId}.{json|html}`

Log artifacts use the pattern:

`gwm-{scan|sync}-{yyyyMMddTHHmmssfff}-{runId}.log`

The JSON report is the canonical machine-readable format. HTML is generated from the same report envelope and is self-contained with embedded CSS. Logs are UTF-8 NDJSON with allowlisted fields and sanitized diagnostic text.

## Configuration behavior

| Setting                     | Default            | Behavior                                                                     |
| --------------------------- | ------------------ | ---------------------------------------------------------------------------- |
| `reporting.formats`         | `['json', 'html']` | JSON is mandatory; HTML is optional                                          |
| `reporting.outputDirectory` | `reports`          | Relative to `ProjectRoot`; rooted paths and `.` / `..` segments are rejected |
| `reporting.keepHistory`     | `true`             | `false` disables timestamped report history                                  |
| `reporting.retentionCount`  | `30`               | Applied separately per mode and format; `0` disables pruning                 |
| `logging.enabled`           | `true`             | `false` creates no log directory or file                                     |
| `logging.path`              | `logs`             | Relative to `ProjectRoot`                                                    |
| `logging.retentionCount`    | `30`               | Applies across Scan and Sync logs; `0` disables pruning                      |

Report and log paths are validated beneath `ProjectRoot`. Retention is restricted to GWM-owned filename patterns in the target directory's direct children; unrelated files and directories are preserved.

## Exit-code contract

| Exit code | Meaning                                                                                                        |
| --------: | -------------------------------------------------------------------------------------------------------------- |
|       `0` | Repository outcomes are successful and no output warnings occurred                                             |
|       `1` | At least one repository needs attention, or an optional HTML/history/logging/retention output warning occurred |
|       `2` | A repository failed, required latest JSON could not be written, or startup/configuration failed                |

Exit code `2` takes precedence over `1`. A required latest JSON write failure cannot be reported as success. Optional output failures do not rewrite repository-level classifications or sync statuses.

## Verification evidence

The user reported these results after removing temporary diagnostics:

| Check                                             | Result                                                                                                                         |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| `Invoke-Pester .\tests\GWM.Integration.Tests.ps1` | 22 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive                                                                      |
| `Invoke-Pester .\tests`                           | 77 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive                                                                      |
| `git diff --check`                                | No whitespace errors; Git emitted LF-to-CRLF conversion warnings for `M2-CLOSEOUT.md`, `M2-PLAN.md`, and `ROADMAP.md` |

Environment: Windows PowerShell 5.1 and Pester 3.4.0, as recorded for this local verification environment. Results were run by the user; no CI result is claimed. The full-suite result applies to the local source/test state after the five-file follow-up diff was applied and before documentation-only closeout edits. The final pre-commit `git diff --check` reported no whitespace errors; Git displayed LF-to-CRLF conversion warnings for the three documentation files listed above.

The integration suite covers the shared Scan/Sync output pipeline, JSON-only mode, disabled history/logging, optional HTML failure, required JSON failure, and exit-code precedence when repository and output failures coexist.

## Final acceptance notes

Manual offline inspection of generated Scan and Sync HTML reports passed:

1. Both reports rendered without observed external network resources.
2. Layout, paths, repository names, and text were readable.
3. Unicode text displayed correctly.
4. Empty-result behavior was not explicitly verified.

The empty-result renderer has automated test coverage, but its output was not separately opened in a browser. PowerShell 7 compatibility and CI status are not claimed. The reported automated results are from Windows PowerShell 5.1 / Pester 3.4.0.

The final code and documentation diffs were reviewed. Closeout commit `a5781a8` and the documentation correction commit `9606a89` were included in PR #8, which was squash-merged into `main` as `227e9d5c1aa5979258ed31ad5d962d90421bc369`. M2 is merged; no v1.0 release is claimed.
