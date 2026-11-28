# Changelog

All notable changes to Git Workspace Manager (GWM) are documented here.

The format follows Keep a Changelog conventions. Versions will use Semantic Versioning once releases begin.

## [Unreleased]

### Added
- Added a shared versioned Scan/Sync report envelope with stable summary counts and explicit output-warning separation.
- Added a standalone self-contained HTML report renderer with HTML encoding for dynamic values.
- Added canonical output path resolution, immutable timestamped history artifacts, atomic latest-artifact writing, and constrained history retention.
- Added per-run UTF-8 NDJSON logging with allowlisted fields, credential/secret redaction, disabled-logging behavior, and chronological retention.
- Added normalized reporting/logging configuration defaults and validation, with updated example settings and configuration documentation.

### Changed
- Updated project status, roadmap, architecture, security, test plan, and M2 plan to distinguish implemented helper modules from pending CLI integration.
- Clarified that reporting/logging settings are validated but are not yet consumed by the complete CLI output pipeline.

### Verification
- User-reported successive full-suite checkpoints: 45, 51, 60, 67, and 72 passed with zero failures as M2 workstreams were added.
- The latest 72-test output did not include exact PowerShell/Pester versions. See [Test Plan](docs/TEST-PLAN.md) and [M2 Execution Pack](docs/M2-EXECUTION-PACK.md) for checkpoint details and remaining checks.
- HTML/history/logging modules are not yet wired into `scripts/GWM.ps1`; end-to-end CLI verification remains pending.

### Planned
- M2-E2/E3: integrate report, HTML, history, and logging outputs into Scan/Sync; define exit-code precedence and test artifact failure isolation.
- M2-E4: complete security/regression review, manual offline HTML checks, compatibility verification, and final acceptance.
- M3 workflow and usability: selective repository operations, clearer setup/configuration validation, and optional VS Code actions.
- M4 release hardening: PowerShell compatibility, performance, CI, security review, and v1.0 release preparation.

## M1 — Foundation (merged)

- Added explicit -Mode Sync command path while keeping Scan as the default local-only, read-only mode.
- Added separate JSON reports for Scan and Sync, per-repository status output, and Sync exit codes.
- Added guarded fast-forward execution, exact fetched-target pinning, state rechecks, and post-update verification.
- Added disposable local Git integration tests and safety regression coverage.
- Classified detached and no-upstream branches before fetch so missing remotes do not mask the actionable NEEDS_ATTENTION state.
- User confirmed all 41 tests pass on Windows PowerShell 5.1 with Pester 3.4.0.
- Merged to main in commit d47379c7a8b51e8cdb6a76042eb3549864ecb620.
