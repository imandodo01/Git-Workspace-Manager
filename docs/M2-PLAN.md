# M2 — Reporting & Observability Plan

## Goal

Make each Scan and Sync run easy to understand, inspect later, and troubleshoot without changing the safety behavior delivered in M1.

M2 is a reporting and operational visibility milestone. It is not a GUI milestone and does not change Git synchronization policy.

## Historical planning baseline

The following records describe the state when M2 was first planned; they are retained as historical context, not as the current implementation status:

- M1 is merged to `main` at `d47379c7a8b51e8cdb6a76042eb3549864ecb620`.
- The user confirmed all 41 Pester tests passed on Windows PowerShell 5.1 with Pester 3.4.0.
- At the planning baseline, Scan and Sync built separate report objects and wrote latest JSON directly. Reporting/logging configuration was not yet normalized by the loader, and HTML/history/logging helpers did not exist.

## Current implementation checkpoint — 2026-11-28

M2-A through M2-E3 are implemented in the current feature branch, including the end-to-end Scan/Sync output pipeline in `scripts/GWM.ps1`.

| Workstream | Current implementation | Verification evidence | Status |
|---|---|---|---|
| M2-A | Shared versioned Scan/Sync report envelope and stable summary counts | Contract tests included in full suite | Implemented and verified |
| M2-B | Self-contained HTML renderer wired into Scan/Sync | Renderer and CLI integration tests included in full suite | Implemented; automated tests passed; manual offline-browser inspection passed for Scan and Sync |
| M2-C | Latest JSON/HTML, immutable timestamped history, atomic latest writes, constrained retention | History tests and CLI artifact integration tests included in full suite | Implemented and verified |
| M2-D | Per-run UTF-8 NDJSON logging, allowlisted fields, redaction, disabled mode, retention | Logging tests and CLI integration tests included in full suite | Implemented and verified |
| M2-E1 | Reporting/logging defaults, normalization, and validation | Configuration tests included in full suite | Implemented and verified |
| M2-E2 | Reporting, history, and logging modules integrated into the CLI | Integration suite: 22 passed, 0 failed | Implemented and verified |
| M2-E3 | Required/optional output failure handling and exit-code precedence | Integration cases cover JSON-only mode, disabled history/logging, optional HTML failure, required JSON failure, and repository-failure precedence | Implemented and verified |
| M2-E4 | Final documentation, security, and regression review | Full suite: 77 passed, 0 failed; documentation and final code diff reviewed; closeout commit `a5781a8` pushed | Automated verification, manual offline HTML inspection, and documentation review complete; PR #8 merged into `main` as `227e9d5c1aa5979258ed31ad5d962d90421bc369` |

The latest results were reported by the user after cleanup of temporary diagnostics:

```text
Invoke-Pester .\tests\GWM.Integration.Tests.ps1
Passed: 22 Failed: 0 Skipped: 0 Pending: 0 Inconclusive: 0

Invoke-Pester .\tests
Passed: 77 Failed: 0 Skipped: 0 Pending: 0 Inconclusive: 0
```

Environment recorded for this checkpoint: Windows PowerShell 5.1 and Pester 3.4.0. These are user-run results, not tests executed by the documentation author. No CI result is claimed.

The report/log pipeline does not change the M1 Git safety contract: Scan remains offline/read-only; Sync remains explicit and fast-forward-only. M2 is not marked accepted/closed until the generated HTML has been opened and inspected with network access disabled and the final branch diff has been reviewed.

## In scope

### 1. Shared report contract

Define one stable, versioned run envelope consumed by JSON and HTML renderers.

Minimum envelope fields:
- `SchemaVersion`: report schema version, initially `1.0`.
- `RunId`: unique GUID in `N` format for this execution.
- `Mode`: `Scan` or `Sync`.
- `GeneratedAt`: ISO-8601 round-trip timestamp with local offset.
- `DurationMs`: non-negative elapsed run duration in milliseconds.
- `WorkspaceRoot`: resolved workspace path.
- `RepositoryCount`: number of repositories processed.
- `Summary`: stable aggregate counts: `Updated`, `UpToDate`, `NeedsAttention`, and `Failed`, including zero-valued statuses.
- `Results`: per-repository results using the existing M1 result data, preserving original property names and meanings.
- `OutputWarnings`: array reserved for report/history/log output warnings; it must not overwrite repository outcomes.

Use PascalCase for the envelope and retain the existing PascalCase M1 result properties. For Scan, map `UP_TO_DATE` to `UpToDate`, `FAILED` to `Failed`, and every other classification (including `NEEDS_ATTENTION`, `AHEAD`, `BEHIND`, `DIVERGED`, `UNKNOWN`, and `INVALID_REPOSITORY`) to `NeedsAttention`. Scan never increments `Updated`. For Sync, map `UPDATED`, `UP_TO_DATE`, and `FAILED` to their matching buckets; all other statuses map to `NeedsAttention`. Preserve the original status in each result. Unknown divergence values remain `null`, never coerced to zero.

Per-repository content should retain the useful M1 fields: repository name/path, branch/upstream where available, classification or sync status, ahead/behind, changed-file summary, before/after/target commits where relevant, reason, recommended action, and fetch/update outcome where relevant.

The contract must distinguish unavailable values from zero and must not silently change the meaning of existing status fields. The report schema and compatibility behavior must be documented before renderer implementation.

### 2. JSON and HTML output

- Keep the existing latest JSON filenames compatible: `latest-scan.json` and `latest-sync.json`.
- Add matching latest HTML outputs: `latest-scan.html` and `latest-sync.html`.
- Render HTML from the same normalized report object as JSON; do not build separate status logic for HTML.
- HTML must be self-contained and usable offline.
- No remote scripts, stylesheets, analytics, images, or active content.
- Encode all filesystem-, Git-, and configuration-derived text for HTML context.
- Use readable status summaries, repository-level detail, and recommended next actions.
- Keep report generation failure visible and return a non-success process result; never report a fully successful run if required output could not be written.

### 3. Report history and retention

- Preserve latest report paths for compatibility.
- Add timestamped historical JSON and HTML artifacts for each completed run.
- Avoid filename collisions for repeated runs in the same second (use runId or an equivalent stable suffix).
- Retention is bounded and configurable; keep the latest artifacts regardless of history pruning.
- Retention must only delete files inside the resolved GWM report-history directory that match GWM's own generated filename pattern.
- Do not delete unrelated files or traverse outside the configured output directory.
- Define whether the retention limit applies per mode and format; default should be predictable and documented.
- A history/retention failure must be reported without hiding the primary Scan/Sync result.

### 4. Operational logs

- Honor `logging.enabled` and the configured log output/retention settings.
- Write one log per run (or another documented bounded strategy) with timestamp and mode.
- Record useful operational events and errors without recording file contents, credentials, environment variables, private keys, or full secret-bearing remote URLs.
- Reuse and extend existing remote URL redaction where applicable; sanitize Git-derived error text before writing it.
- Logs are local artifacts, ignored by Git, and have documented retention.
- Logging failure must not change a safe Git decision or cause the tool to claim a repository update that did not occur. Surface the logging failure in the terminal/report.

### 5. Configuration

- Validate reporting/logging settings and provide safe defaults.
- Resolve relative output directories deterministically and document the base directory.
- Keep local paths and machine-specific values out of tracked files.
- Ensure the example settings match what the implementation actually supports.
- Do not add a mandatory runtime dependency.

## Out of scope

- Selective repository Sync or per-repository Sync controls (M3).
- VS Code open actions (M3).
- GUI, tray application, background service, scheduler, or automatic synchronization.
- Remote report hosting, telemetry, analytics, or cloud storage.
- Credential management or authentication changes.
- DevEnv Manager integration.
- Changes to the M1 rule that Sync is explicit and fast-forward-only.

## Workstreams and dependencies

| ID | Workstream | Deliverable | Dependency / boundary | Verification |
|---|---|---|---|---|
| M2-A | Report contract | Versioned report model and status/summary normalization | Blocking; agree before renderer/history consumers | Contract tests for Scan and Sync, stable JSON fields |
| M2-B | HTML renderer | Self-contained Scan and Sync HTML generated from report model | Depends on M2-A; owns renderer/template files | HTML output tests, hostile text encoding, offline/self-contained check |
| M2-C | History and retention | Timestamped JSON/HTML history plus bounded pruning | Depends on M2-A and output-directory semantics; avoid overlapping renderer files | Collision, retention, latest-file preservation, path-boundary tests |
| M2-D | Logging | Per-run local logs and bounded retention | Can proceed after config/path/redaction contract; separate logging module/files | Enabled/disabled behavior, retention, redaction, failure isolation |
| M2-E | Security, tests, docs | Cross-cutting tests and updated operational documentation | Test cases can be drafted after M2-A contract; final integration depends on A–D | Full Pester suite, static review, manual browser/PowerShell checks |

### Suggested execution order

1. **Contract checkpoint:** settle report envelope, filename patterns, output-directory base, retention semantics, and logging failure behavior. This is the only initial blocking design task.
2. **Parallel implementation:** after the checkpoint, M2-B (HTML renderer) and M2-D (logging) can proceed independently with separate file ownership. M2-C can proceed once the artifact naming and directory contract is fixed.
3. **Continuous verification:** add focused tests with each workstream; do not wait until all implementation is complete.
4. **Integration:** integrate workstreams into the CLI entry point, resolve any shared-file changes under one owner, and run combined regression tests.
5. **Acceptance review:** inspect generated reports/logs, validate retention boundaries, verify PowerShell 5.1, then update milestone status.

Parallelism is conditional on available contributors/agents and isolated ownership. If only one implementation lane is available, complete the same workstreams sequentially without creating artificial branches.

## Acceptance criteria

### Report contract and output
- [ ] Scan and Sync produce the same documented PascalCase envelope shape with `SchemaVersion`, `RunId`, `Mode`, `GeneratedAt`, `DurationMs`, `WorkspaceRoot`, `RepositoryCount`, `Summary`, `Results`, and `OutputWarnings`.
- [ ] Summary counts are deterministic and include zero counts for supported statuses.
- [ ] Existing latest JSON filenames remain available.
- [ ] Matching latest HTML reports are produced for both modes.
- [ ] HTML is self-contained and works without network access.
- [ ] HTML values containing `<`, `>`, `&`, quotes, Unicode, and line breaks render as text, not executable markup.
- [ ] Report write failures are surfaced and do not produce a false-success exit result.

### History and retention
- [ ] Each successful report generation creates uniquely named historical JSON and HTML files.
- [ ] Latest report files always point to the newest completed run.
- [ ] Retention removes only old GWM-generated artifacts inside the configured report directory.
- [ ] Retention limits are deterministic, documented, and tested for Scan and Sync.
- [ ] Invalid paths or retention settings fail safely without deleting unrelated files.

### Logging and privacy
- [ ] `logging.enabled=false` creates no log file.
- [ ] Enabled logging records run start/end, mode, counts, and actionable operational errors.
- [ ] Log rotation/retention is bounded and tested.
- [ ] Logs and reports do not contain credential-bearing URLs, tokens, passwords, environment variables, or repository file contents.
- [ ] A logging failure is visible but does not alter repository safety decisions or mask a Sync failure.

### Regression and compatibility
- [ ] All existing M1 safety tests continue to pass unchanged in meaning.
- [ ] Integration tests use disposable local Git repositories and temporary output directories only.
- [ ] No test reads, writes, or deletes files from the user's configured workspace.
- [ ] PowerShell 5.1 with Pester 3.4.0 remains supported.
- [ ] PowerShell 7 is tested where available; any compatibility gap is documented.
- [ ] Example configuration and documentation match implemented behavior.

## Resolved design decisions and current acceptance boundary

1. **Output directory semantics — resolved:** reporting/logging paths are relative to ProjectRoot; rooted paths and explicit `.`/`..` segments are rejected. Defaults are `reports` and `logs`.
2. **Report compatibility — implemented:** Scan and Sync share a versioned envelope, preserve repository result properties, and retain unavailable divergence values as null.
3. **History and retention — implemented:** history is stored under `<reporting.outputDirectory>/history`; names include mode, millisecond timestamp, and run ID. Retention is applied separately per mode and format, default 30; zero disables pruning. Latest artifacts are not part of history pruning.
4. **Logging privacy — implemented:** one UTF-8 NDJSON log is written per run when enabled. Fields are allowlisted and sensitive URL/user-info, common secret assignments, and Bearer values are redacted. Logging retention defaults to 30 files across Scan and Sync; zero disables pruning.
5. **Output failure semantics — implemented and integration-tested:** latest JSON is required and its failure produces exit code 2. HTML, history, and logging are optional; their failures are surfaced as output warnings and produce exit code 1 unless a repository/required-output failure already requires exit code 2. Repository outcomes remain distinct from output warnings.
6. **Configuration formats — implemented:** JSON is mandatory; HTML is optional. `keepHistory=false` disables timestamped history, and `logging.enabled=false` causes no log-directory or log-file side effects.
7. **Acceptance boundary:** Scan and Sync HTML were manually inspected offline. Layout, Unicode, paths, and repository names were readable, with no external dependency observed. The empty-result renderer has automated test coverage but was not separately inspected in a browser. The final code and documentation diffs were reviewed. The pre-commit `git diff --check` found no whitespace errors; Git emitted LF-to-CRLF conversion warnings for three documentation files. PowerShell 7 compatibility and CI are not claimed. PR #8 was squash-merged into `main` as `227e9d5c1aa5979258ed31ad5d962d90421bc369`.

## M2 exit gate

M2 is complete only when all acceptance criteria are met, the combined Pester suite passes on the supported PowerShell environment, manual HTML inspection is completed, the final diff is reviewed, and the milestone documentation accurately records what was verified.
