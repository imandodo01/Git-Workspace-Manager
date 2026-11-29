# Changelog

All notable changes to Git Workspace Manager (GWM) are documented here.

The format follows Keep a Changelog conventions. Released versions use Semantic Versioning.

## [Unreleased]

### Added
- Added an optional WPF desktop dashboard preview hosted by Windows PowerShell 5.1. It invokes the existing CLI for Scan/Sync, requires a completed Scan and explicit confirmation before Sync, displays repository metadata and Sync outcomes, and reads existing JSON history. The GUI is not part of the published v1.0.0 release and remains pending Windows runtime verification.
- Added last-commit subject/timestamp and Sync-eligibility metadata to shared repository inspection results for the GUI and JSON report consumers.
- Included the optional GUI launcher and script in the portable package builder allowlist, with packaging assertions and a manual Windows GUI verification plan.

## [1.0.0] — 2026-11-28

### Released
- Published the first stable [GitHub Release v1.0.0](https://github.com/imandodo01/Git-Workspace-Manager/releases/tag/v1.0.0).
- Created tag `v1.0.0` targeting `main` at commit `b080dfc90c9636b080757d3d007e95b06d47e1c5`.
- Published portable assets: `GWM-portable.zip` and `GWM-portable.zip.sha256`.
- GitHub reports the ZIP asset SHA-256 digest as `8de8be50e1382637c78293aea451a9e50fc0e8b49b7e8eaed47654719d1e1691`.
- Release verification remains as recorded below: Windows PowerShell 5.1 / Pester 3.4.0, 100 tests passed, 0 failed, 0 skipped; portable package smoke-tested from an extracted copy.
- PowerShell 7 compatibility remains unverified and is not claimed in v1.0.0.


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

### Verification — M4 final closeout (2026-11-28)

- PR [#10 — M4: Release hardening](https://github.com/imandodo01/Git-Workspace-Manager/pull/10) merged to `main` as `371c1f126bb0676b04a647d85fba4be054fb0708`.
- Full Pester suite: **100 passed, 0 failed** on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0; tested branch HEAD `549b5001ebc02e1bb0c7be620bcc20e442afd06b`.
- Packaging regression tests: **4 passed, 0 failed**.
- `git diff --check main...HEAD`: clean.
- Final portable package rebuilt and smoke-tested from an extracted copy: Help, Initialize, and Scan succeeded; HTML, JSON, and log artifacts were generated.
- Scale baseline: 10/50/100 disposable local repositories, one run each; 0 failed repositories. Exit code 1 was expected because the fixtures had no upstreams. Timings are preliminary, not formal performance limits; see [M4 Execution Pack](docs/M4-EXECUTION-PACK.md).
- PowerShell 7 remains unverified. CI was subsequently added as a post-M4 follow-up in [PR #11](https://github.com/imandodo01/Git-Workspace-Manager/pull/11); its first hosted run [#46160218506](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160218506) passed **100/100 tests**. The workflow was merged to `main` through PR #11 as squash commit `d522a31744fd9f16eafc8576db272d15b956b632`. A second hosted run after documentation updates also passed 100/100 tests. No release tag or published release was created.

### Verification — CI runtime maintenance (2026-11-28)

- [PR #12 — Update checkout action to Node.js 24](https://github.com/imandodo01/Git-Workspace-Manager/pull/12) upgraded `actions/checkout` from `v4` to `v7`.
- Merged to `main` as `00a389cf1af089a5e9c2b1c783d865970dffdfdf`.
- Hosted run [#46161521916](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46161521916): **100 passed, 0 failed, 0 skipped** on Windows PowerShell 5.1 / Pester 3.4.0.
- The action now uses Node.js 24; the PowerShell runtime baseline and PR-only trigger remain unchanged.

## M1 — Foundation (merged)

- Added explicit -Mode Sync command path while keeping Scan as the default local-only, read-only mode.
- Added separate JSON reports for Scan and Sync, per-repository status output, and Sync exit codes.
- Added guarded fast-forward execution, exact fetched-target pinning, state rechecks, and post-update verification.
- Added disposable local Git integration tests and safety regression coverage.
- Classified detached and no-upstream branches before fetch so missing remotes do not mask the actionable NEEDS_ATTENTION state.
- User confirmed all 41 tests pass on Windows PowerShell 5.1 with Pester 3.4.0.
- Merged to main in commit d47379c7a8b51e8cdb6a76042eb3549864ecb620.
