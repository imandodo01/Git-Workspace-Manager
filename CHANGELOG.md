# Changelog

All notable changes to Git Workspace Manager (GWM) are documented here.

The format follows Keep a Changelog conventions. Versions will use Semantic Versioning once releases begin.

## [Unreleased]

### Added
- Added Windows PowerShell 5.1 hardening for UTF-8 JSON configuration, strict recursive-discovery boolean validation, workspace reparse-point boundary checks, discovery reparse-point skipping, and safer history retention.
- Added a disposable 10/50/100-repository Scan scale harness.
- Added an allowlisted portable ZIP package builder with SHA-256 sidecar and packaging regression tests.
- Added a shared versioned Scan/Sync report envelope with stable summary counts and explicit output-warning separation.
- Added a standalone self-contained HTML report renderer with HTML encoding for dynamic values.
- Added canonical output path resolution, immutable timestamped history artifacts, atomic latest-artifact writing, and constrained history retention.
- Added per-run UTF-8 NDJSON logging with allowlisted fields, credential/secret redaction, disabled-logging behavior, and chronological retention.
- Added normalized reporting/logging configuration defaults and validation, with updated example settings and configuration documentation.
- Integrated Scan/Sync CLI output generation for latest JSON, optional self-contained HTML, timestamped history, and privacy-safe per-run logs.

### Changed
- Hardened forced package replacement: build and checksum in a destination-volume staging directory, back up prior artifacts during promotion, and attempt rollback on promotion failure.
- Integrated the shared reporting, history, and logging modules into the Scan/Sync CLI flow using normalized settings and ProjectRoot-relative output paths.
- Defined exit-code precedence: `2` for repository failures, required latest JSON failures, or fatal startup/configuration failures; otherwise `1` for attention states or optional output warnings; `0` only when none of those conditions occur.
- Added fail-closed CLI event classification for unexpected repository statuses and expanded secret redaction to cover quoted multi-word values and Bearer authorization values.

### Verification
- Latest user-reported local verification: **22 integration tests passed** and **77 tests passed** in the full Pester suite, with zero failures, skips, pending, or inconclusive tests.
- Environment: Windows PowerShell 5.1 and Pester 3.4.0.
- The user manually inspected generated Scan and Sync HTML reports offline; layout, Unicode, paths, and repository names were readable, and no external dependency was observed.
- The empty-result HTML renderer has automated test coverage, but that output was not separately inspected in a browser.
- The latest reported `git diff --check` found no whitespace errors; Git displayed LF-to-CRLF conversion warnings for documentation files. No CI run or PowerShell 7 compatibility result is claimed.

### M4 verification — 2026-11-28
- User-reported full Pester suite: 98 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0; tested code/test SHA `481e8f84b95380be9876269759149a643f23ecc8`.
- Scale baseline recorded for 10/50/100 disposable local repositories; all report counts matched and failed count was zero. Exit code 1 was expected because fixtures had no upstreams. Results are a single preliminary run, not a formal performance limit.
- Portable ZIP built successfully; SHA-256: `8de6c9967117546cc73a348f9ab559db364a48e58919b9faf2cbfd0dabb5f046`. Package tests and extracted Help, Initialize/no-overwrite, and Scan smoke tests passed. Scan generated JSON/HTML reports for one disposable repository; the expected no-upstream attention result had zero failed repositories, and before/after Git checks confirmed HEAD and working tree were unchanged.
- PowerShell 7 and CI are not verified; no release or publication is authorized by this entry.

## M1 — Foundation (merged)

- Added explicit -Mode Sync command path while keeping Scan as the default local-only, read-only mode.
- Added separate JSON reports for Scan and Sync, per-repository status output, and Sync exit codes.
- Added guarded fast-forward execution, exact fetched-target pinning, state rechecks, and post-update verification.
- Added disposable local Git integration tests and safety regression coverage.
- Classified detached and no-upstream branches before fetch so missing remotes do not mask the actionable NEEDS_ATTENTION state.
- User confirmed all 41 tests pass on Windows PowerShell 5.1 with Pester 3.4.0.
- Merged to main in commit d47379c7a8b51e8cdb6a76042eb3549864ecb620.
