# M4 — Release & Hardening Execution Pack

**Status:** Complete and merged to `main` through [PR #10](https://github.com/imandodo01/Git-Workspace-Manager/pull/10) on 2026-11-28. GWM v1.0.0 was subsequently published as the first stable GitHub Release on 2026-11-28.
**Merge commit:** `371c1f126bb0676b04a647d85fba4be054fb0708`
**Tested branch HEAD:** `549b5001ebc02e1bb0c7be620bcc20e442afd06b`
**Baseline:** `main` at `909946452111859b66afc6e337fbd8cc7b1c5878`
**Scope approval:** User approved M4 Release & Hardening on 2026-11-28.
**Runtime:** Windows PowerShell 5.1.26100.9818, Pester 3.4.0, Git 2.45.1.windows.1.
**Compatibility boundary:** PowerShell 7 remains unverified.

## 1. Goal and scope

M4 established evidence that GWM can be operated and distributed reliably without weakening the existing repository-preservation and explicit-Sync safety model. It was a release-hardening milestone, not a feature expansion milestone.

GWM remains an independent, focused Windows-first utility. Integration with DevEnv Manager is not part of the current scope and may only be reconsidered through a separate decision.

## 2. Completed work

### Runtime, configuration, and filesystem safety

- Settings and repository-registry JSON are read explicitly as UTF-8.
- `workspace.recursiveDiscovery` rejects non-boolean JSON values instead of coercing them.
- Workspace containment checks reject existing reparse-point segments beneath the configured workspace for registry paths.
- Automatic discovery skips reparse-point directories.
- History retention rechecks that deletion candidates are regular, non-reparse-point files immediately before deletion.
- Integration test helpers select the PowerShell executable matching the current Pester host.
- Regression coverage includes invalid discovery booleans, UTF-8 non-ASCII workspace paths, and junction-based workspace escapes/discovery.

### Scale measurement

- Added `tests/Measure-GWM.Scale.ps1` using disposable local Git repositories.
- Default fixture sizes: 10, 50, and 100 repositories.
- Measures Scan only; no remote, fetch, or Sync operation is performed.
- Results are a preliminary single-machine, single-run baseline, not a formal performance limit.

| Repositories | Wall clock | Report duration | Exit code | Needs attention | Failed |
|---:|---:|---:|---:|---:|---:|
| 10 | 3,048 ms | 2,517 ms | 1 | 10 | 0 |
| 50 | 12,417 ms | 11,771 ms | 1 | 50 | 0 |
| 100 | 22,901 ms | 22,253 ms | 1 | 100 | 0 |

The disposable fixtures had no configured upstreams, so each repository correctly returned `NEEDS_ATTENTION` and the process exit code was 1. All report counts matched the requested fixture sizes and all runs recorded zero failed repositories. These measurements are indicative only; repeat comparable runs before setting a performance target.

### Portable package and replacement safety

- Added an allowlisted portable ZIP builder with a SHA-256 sidecar.
- The builder creates ZIP and checksum artifacts in a unique staging directory on the destination volume.
- Existing artifacts are not moved until both staged artifacts exist.
- With `-Force`, prior artifacts are backed up before promotion. If promotion fails, the builder attempts rollback. If rollback also fails, it preserves the staging directory and reports its path so backups are not silently deleted.
- Output paths occupied by directories are rejected.
- Packaging regression tests cover successful forced replacement with checksum alignment and preservation of existing artifacts when source validation fails.
- The final package was rebuilt and smoke-tested from an extracted copy. Help, Initialize, and Scan succeeded; HTML, JSON, and log artifacts were generated.

## 3. Final verification evidence

All results below were reported by the user from the Windows environment and recorded in PR #10. They are bound to the tested feature-branch HEAD, not inferred from documentation-only status.

| Check | Result | Environment / evidence |
|---|---|---|
| Full Pester suite | **100 passed, 0 failed** | Windows PowerShell 5.1.26100.9818 / Pester 3.4.0; tested SHA `549b5001ebc02e1bb0c7be620bcc20e442afd06b` |
| Packaging tests | **4 passed, 0 failed** | Included in the full suite |
| Diff whitespace check | **Clean** | `git diff --check main...HEAD` |
| Portable package rebuild | **Passed** | Final builder revision rebuilt the portable ZIP |
| Extracted-package Help | **Passed** | Help completed successfully |
| Extracted-package Initialize | **Passed** | Initialize completed successfully |
| Extracted-package Scan | **Passed** | Scan completed and generated HTML, JSON, and log artifacts |
| PowerShell 7 | **Not tested** | Runtime unavailable in the user's test environment |
| GitHub Actions PR validation | **Passed (two runs)** | PR #11 runs [#46160218506](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160218506) and [#46160533879](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160533879): Windows PowerShell 5.1 / Pester 3.4.0; each passed 100 tests with 0 failures and 0 skips. Workflow merged to `main` in squash commit `d522a31744fd9f16eafc8576db272d15b956b632`. |

The package smoke-test record confirms the three CLI entry scenarios and artifact generation. The detailed earlier disposable-repository preservation check is historical evidence for the previous package-builder revision; do not use it as proof of the final forced-replacement rollback path.

## 4. Compatibility and residual limitations

- Windows PowerShell 5.1 is the verified runtime and remains the minimum compatibility target.
- PowerShell 7 compatibility is unverified; do not claim it is supported until the suite and relevant manual scenarios run under an actual PowerShell 7 host.
- The exact Windows OS edition/build and architecture were not separately captured.
- Git 2.45.1.windows.1 was present during the final test session.
- Scale results are preliminary single-run measurements, not formal limits.
- The source-level security review is not a penetration test.
- A minimal PR-only Windows PowerShell 5.1 / Pester 3.4.0 workflow was merged to `main` through PR #11. Both hosted PR runs passed 100/100 tests. PR #12 subsequently upgraded `actions/checkout` to `v7` (Node.js 24 runtime); hosted run #46161521916 passed 100 tests with 0 failures and 0 skips.

See [Compatibility Matrix](COMPATIBILITY.md) for the concise environment matrix.

## 5. Product safety boundaries retained

- Scan remains offline and read-only.
- Sync remains explicit, clean-tree, pinned-target, fast-forward-only.
- No reset, clean, stash, rebase, commit, push, force-push, automatic conflict resolution, or automatic repair.
- Tests use disposable local Git repositories, never the user's live workspace as a destructive fixture.
- GWM remains independent from DevEnv Manager.
- No scheduled or push-to-main CI automation was introduced. The PR-only validation workflow is merged in PR #11 and now uses `actions/checkout@v7` following PR #12; the post-upgrade run passed 100/100 tests.

## 6. Release decision

M4 implementation and verification are complete, and the first stable release has been published.

### v1.0.0 publication record

- GitHub Release: [Git Workspace Manager v1.0.0](https://github.com/imandodo01/Git-Workspace-Manager/releases/tag/v1.0.0).
- Published: 2026-11-28 (GitHub timestamp: `2026-11-28T17:45:53Z`).
- Tag: `v1.0.0`, targeting commit `b080dfc90c9636b080757d3d007e95b06d47e1c5` on `main`.
- Release assets:
  - `GWM-portable.zip` — 40,036 bytes; GitHub asset digest `sha256:8de8be50e1382637c78293aea451a9e50fc0e8b49b7e8eaed47654719d1e1691`.
  - `GWM-portable.zip.sha256` — 84 bytes.
- Release assets are available from the GitHub Release page. The ZIP digest above is the SHA-256 digest reported by GitHub for the uploaded ZIP asset.
- Runtime support remains Windows PowerShell 5.1. PowerShell 7 compatibility is unverified and is not claimed in v1.0.0.

The release publication is separate from the M4 implementation merge; it completes the v1.0.0 distribution milestone without changing the original M4 verification evidence.


## 7. Post-M4 CI follow-up (2026-11-28)

A separate, minimal PR-validation workflow was added after M4 closeout so the original M4 scope and evidence remain intact.

- Workflow: `.github/workflows/windows-pester.yml`.
- Pull request: [#11 — Windows PowerShell Pester validation](https://github.com/imandodo01/Git-Workspace-Manager/pull/11).
- Trigger: pull requests targeting `main`, filtered to PowerShell source, tests, launcher, and the workflow file.
- Runner/runtime: `windows-latest`, Windows PowerShell 5.1.
- Test dependency: Pester 3.4.0.
- Permissions: `contents: read` only.
- Safeguards: 15-minute job timeout and cancellation of superseded runs.
- Excluded: push-to-main, schedules, manual dispatch, scale benchmarks, package creation, artifact upload, and release/deployment.
- First hosted run: [#46160218506](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160218506) completed successfully on 2026-11-28: **100 passed, 0 failed, 0 skipped**. Test execution took approximately 90.64 seconds.
- Second hosted run after documentation updates: [#46160533879](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160533879) also completed successfully.
- PR #11 was merged to `main` on 2026-11-28 as squash commit `d522a31744fd9f16eafc8576db272d15b956b632`. The workflow now validates matching pull requests targeting `main`; it is not automatically configured as a required branch-protection check.
- The initial Node.js 20 deprecation warning from `actions/checkout@v4` was addressed in [PR #12 — Update checkout action to Node.js 24](https://github.com/imandodo01/Git-Workspace-Manager/pull/12). The PR upgraded the action to `actions/checkout@v7` without changing the PowerShell test runtime, triggers, permissions, or job safeguards.
- Post-upgrade hosted run [#46161521916](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46161521916) completed successfully on 2026-11-28: **100 passed, 0 failed, 0 skipped** (Windows PowerShell 5.1 / Pester 3.4.0; test execution approximately 86.06 seconds).
- PR #12 merged to `main` as commit `00a389cf1af089a5e9c2b1c783d865970dffdfdf`.

This follow-up does not change the M1–M4 completion status or the PowerShell 7 compatibility limitation.
