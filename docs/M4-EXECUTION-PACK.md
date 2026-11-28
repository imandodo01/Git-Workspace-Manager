# M4 — Release & Hardening Execution Pack

**Status:** M4 implementation and prior Windows PowerShell 5.1/package smoke verification are complete. Final-review fixes for package replacement safety and verification-record consistency are implemented; focused runtime verification of those fixes remains pending. Merge/tag/publish require separate approval.
**Branch:** `feature/m4-release-hardening`
**Base:** `main` at `909946452111859b66afc6e337fbd8cc7b1c5878`
**Scope approval:** User approved the M4 Release & Hardening scope on 2026-11-28.
**Release target:** Candidate for tagged `v1.0.0`; no release/tag is authorized by this plan alone.

## 1. Goal

Establish evidence that GWM can be installed and used reliably in its declared Windows/PowerShell environments, without weakening the existing repository-preservation and explicit-Sync safety model.

M4 is a release-hardening milestone, not a feature expansion milestone. Fixes and small supporting changes are in scope when the audit identifies a concrete correctness, security, compatibility, reliability, or release-readiness gap.

## 2. Baseline facts

- M1, M2, and M3 are complete and merged to `main`.
- Baseline `main` commit: `909946452111859b66afc6e337fbd8cc7b1c5878`.
- M3 verification reported by the user: 93 passed, 0 failed, 0 skipped on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0.
- Manual M3 checks covered Help, initialization/no-overwrite, VS Code opening, and selective Scan.
- PowerShell 7 compatibility is not verified.
- CI and release packaging are not verified.
- GWM's project instructions require Windows PowerShell 5.1 compatibility and prefer PowerShell 7 compatibility.
- GWM remains an independent Windows-first utility; DevEnv Manager integration is out of scope.

## 3. Workstreams

### M4-01 — Runtime and platform compatibility

**Purpose:** Establish explicit support claims and verify the oldest supported runtime.

Work:
- Run the full Pester suite on Windows PowerShell 5.1 and PowerShell 7.
- Verify launcher behavior, native Git process invocation, exit-code propagation, argument forwarding, UTF-8/Unicode, path handling, and report/log output on both runtimes.
- Record exact Windows, PowerShell, Pester, and Git versions.
- Fix only demonstrated compatibility defects.
- Add `docs/COMPATIBILITY.md` and keep supported environments distinct from tested environments.

Acceptance:
- Windows PowerShell 5.1 remains supported and the complete suite passes.
- PowerShell 7 support is either verified or explicitly marked best-effort/unsupported with known limitations.
- No compatibility claim is made without evidence tied to the tested commit.

### M4-02 — Reliability and edge-case hardening

**Purpose:** Validate behavior under realistic failure and boundary conditions.

Audit/test areas:
- Workspace discovery at increasing repository counts and with nested/large directory trees.
- Missing Git/VS Code CLI, inaccessible repositories, missing remotes, failed Git commands, malformed configuration, and interrupted output operations.
- Paths containing spaces, Unicode, long segments, and boundary-like names.
- Repository disappearance or state change during a run.
- Per-repository failure isolation and preservation of independent results.
- Output path collisions, reparse points, atomic replacement fallback, and retention boundaries.

Acceptance:
- Each material edge case has a test or documented manual verification.
- Failures are actionable and fail closed.
- One repository's failure does not corrupt or suppress independent repository results.
- No test uses the user's live workspace as a destructive fixture.

### M4-03 — Performance and scale

**Purpose:** Measure rather than speculate about scaling limits.

Work:
- Establish repeatable temporary workspaces containing 10, 50, and 100 repositories, with representative Git history and working-tree states.
- Measure discovery and Scan duration; measure Sync only against disposable local bare remotes.
- Record environment, fixture shape, warm/cold conditions where relevant, and per-run timings.
- Identify bottlenecks before considering optimization.

Acceptance:
- Baseline measurements and a reasonable operating envelope are documented.
- Any optimization is tied to a measured bottleneck and retains safety behavior.
- No arbitrary performance target is invented before baseline measurement.

### M4-04 — Security and safety review

**Purpose:** Reconfirm that hardening does not weaken GWM's trust boundaries.

Review:
- Argument-safe Git process invocation and untrusted repository/configuration values.
- Workspace and output path containment, symlink/junction/reparse-point handling, and time-of-check/time-of-use boundaries.
- Secret redaction in terminal output, reports, and logs.
- HTML encoding and JSON/report contract stability.
- Retention ownership patterns and deletion safeguards.
- Scan remains offline/read-only; Sync remains explicit, clean-tree, pinned-target, fast-forward-only.
- No reset, clean, stash, rebase, commit, push, force-push, automatic conflict resolution, or automatic repair.

Acceptance:
- Findings are prioritized by concrete impact and resolved or explicitly accepted/deferred.
- Regression tests cover material findings.
- No destructive operation is tested against a real user workspace.

### M4-05 — Test strategy and CI readiness

**Purpose:** Make verification repeatable while controlling automation cost.

Work:
- Review current Pester coverage and test isolation.
- Verify the suite on supported local runtimes before adding CI.
- Inspect repository automation triggers and estimate the effect of any workflow.
- Propose the smallest useful CI design (likely Windows runner coverage for supported PowerShell versions).
- Do not add recurring, push-triggered, or PR-triggered automation until its cost and trigger behavior are clear and authorized.

Acceptance:
- A documented verification command and environment matrix exists.
- CI decision and trigger policy are recorded.
- If CI is approved and implemented, its results are bound to the exact commit and do not replace local verification.

### M4-06 — Documentation and operational readiness

**Purpose:** Make setup, operation, and troubleshooting understandable without development-session context.

Work:
- Reconcile README status and quick start with the current M1–M3 implementation.
- Document prerequisites, supported/tested versions, install/setup, Scan/Sync/OpenRepository, selective execution, reports/logs, exit codes, troubleshooting, and known limitations.
- Ensure configuration examples match runtime behavior.
- Prepare changelog and release notes.

Acceptance:
- A clean user can follow the docs from clone to first Scan.
- All operational and safety claims match implementation and verification evidence.
- No personal paths, local repository inventories, credentials, or runtime artifacts are tracked.

### M4-07 — Packaging and release-candidate validation

**Purpose:** Prove GWM can be distributed and used from a clean extracted copy.

Work:
- Choose a minimal portable distribution format (initial candidate: ZIP).
- Define exactly which source, launcher, config templates, docs, and license files belong in the package.
- Exclude tests, local settings, logs, reports, and development-only artifacts unless deliberately included.
- Validate initialization and Help from a clean extracted directory.
- Validate Scan using a disposable workspace.
- Prepare version/changelog/release notes and a release checklist.

Acceptance:
- The package works from a clean path containing spaces.
- No development-machine absolute path is required.
- Package contents and checksums are reproducible.
- Release readiness is reported separately from the decision to publish/tag.

## 4. Execution sequence

1. **Audit and plan:** inspect all source, tests, project instructions, automation configuration, and current docs; record findings and prioritize gaps.
2. **Compatibility and reliability:** fix verified runtime/edge-case defects and add focused regression coverage.
3. **Security and performance:** complete targeted review and establish scale measurements; optimize only where evidence justifies it.
4. **Quality gate:** run consolidated local regression on each supported runtime; review final diff and exact SHA.
5. **Documentation and packaging:** finalize user docs, compatibility matrix, release notes, and clean-package validation.
6. **Release decision:** report evidence and residual risks. Tagging/publishing requires explicit user approval.

Work may be reordered when an audit finding materially changes risk or dependency order. No new user-facing feature is planned.

## 5. Baseline test inventory

Current repository test files identified on baseline `main`:
- `GWM.Cli.Tests.ps1`
- `GWM.Configuration.Tests.ps1`
- `GWM.Core.Tests.ps1`
- `GWM.History.Tests.ps1`
- `GWM.Integration.Tests.ps1`
- `GWM.Logging.Tests.ps1`
- `GWM.Reporting.Tests.ps1`
- `GWM.ReportingContract.Tests.ps1`
- `GWM.Safety.Tests.ps1`
- `GWM.Selection.Tests.ps1`
- `GWM.Sync.Tests.ps1`

The baseline M3 result was 93/93. The current M4 full-suite result is recorded in Section 12 and supersedes that historical baseline for the tested M4 code/test checkpoint.

## 6. Initial audit notes

- The reviewed recursive Git tree contains no `.github` directory or workflow files. No repository-defined GitHub Actions workflow is present; no CI trigger or CI cost is active from this repository.
- Integration test helpers now select the PowerShell executable matching the current Pester host. PowerShell 7 execution remains unverified because it is unavailable in the user's environment.
- Existing automated tests cover many Git safety, report, retention, selection, and output-failure cases. M4 should extend coverage only where the audit identifies a gap.
- README status now records M1–M4 progress, including the M3 merge and current M4 verification position.
- The user has reported preference for controlling CI usage/cost. CI must be evaluated with that constraint; do not trigger paid/metered automation without the required approval.

## 7. Verification record

| Check | Result | Environment / evidence |
|---|---|---|
| Baseline branch/commit | Confirmed | `main` at `909946452111859b66afc6e337fbd8cc7b1c5878` |
| Full Pester suite | Passed by user | 98 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; Windows PowerShell 5.1.26100.9818 / Pester 3.4.0; exact tested code/test SHA `481e8f84b95380be9876269759149a643f23ecc8` |
| Diff whitespace check | Passed by user | After syncing documentation-only commit `434bea0ec5184225e280bef56b7f0b1e7126fe43`, `git diff --check main...HEAD` completed with no output; working tree clean and branch up to date |
| Scale harness | Passed with expected attention outcome | 10/50/100 disposable local repositories; 0 failed in all runs; exit code 1 because all fixtures lacked upstreams; one run only, preliminary measurements recorded below |
| PowerShell 7 | Not run | Not installed/available in user's current environment; compatibility remains unverified |
| GitHub Actions inventory | Confirmed absent | Recursive Git tree at the reviewed branch revision contains no `.github` directory or workflow files |
| Package builder | Passed by user on the prior builder revision | Generated `dist/GWM-portable.zip` and SHA-256 sidecar. SHA-256: `8de6c9967117546cc73a348f9ab559db364a48e58919b9faf2cbfd0dabb5f046`. The revised forced-replacement path requires retesting |
| Package validation | Passed by user on the prior builder revision | Full-suite packaging tests passed; ZIP contents were inspected; extracted package in a path containing spaces passed Help, Initialize/no-overwrite, and Scan. The disposable repository remained unchanged. Final-review changes to forced replacement now require focused retesting |

## 8. Out of scope and approvals

- No GWM/DEM integration.
- No GUI, background scheduler, cloud service, or credential manager.
- No automatic Git repair or destructive operation.
- No release tag, publication, or distribution announcement without explicit approval.
- No new recurring or push/PR-triggered CI automation without cost/trigger review and required approval.

## 9. Current next action

Run the focused packaging tests and full Pester suite against the final-review changes, rebuild and smoke-test the portable package, then perform the final branch/diff review. Reconcile the exact tested SHA and results in this pack. Do not publish, tag, or merge without separate approval.


## 10. Initial source audit findings

The following are source-review findings against baseline `main`. They are not yet confirmed by runtime reproduction; regression tests and runtime verification are required before treating fixes as complete.

| Priority | Area | Finding | Risk / consequence | Proposed response |
|---|---|---|---|---|
| Must fix | Workspace boundary | Repository registry paths are checked with lexical `GetFullPath` + prefix comparison, but unlike report/log paths they are not checked for existing reparse-point segments or resolved target containment. | A directory junction/symlink inside the configured workspace could point to a Git working tree outside it and still pass the lexical boundary check. | Add a shared, Windows-compatible path-boundary check for registered and discovered repository paths; reject unsafe reparse-point traversal and add isolated tests. |
| Should fix | Configuration validation | `workspace.recursiveDiscovery` is cast to `[bool]` without checking that the JSON value is actually a boolean. | Invalid strings/numbers can silently become a boolean instead of producing the documented configuration error. | Validate the JSON type before assigning the normalized setting; add invalid-type tests. |
| Should fix | Text encoding | `Read-GwmJsonFile` uses `Get-Content -Raw` without an explicit encoding. | UTF-8 configuration containing non-ASCII paths may be interpreted differently by Windows PowerShell 5.1 and PowerShell 7. | Define and test the config-file encoding contract; use explicit decoding compatible with PS 5.1 and PS 7. |
| Should fix | History retention | History retention revalidates the candidate path/name before deletion but does not re-read the final file attributes immediately before deletion, unlike log retention. | The implementation is weaker than the documented reparse-point/regular-file final-check contract in a race window. | Add a final regular-file/non-reparse-point check immediately before deletion and regression coverage. |
| Should fix | PowerShell 7 testability | The integration test helper launches `powershell.exe` explicitly. | Running Pester under `pwsh` would still exercise the entry point under Windows PowerShell, so it would not prove PS 7 CLI compatibility. | Resolve the current PowerShell executable from the test host and verify both runtime paths. |
| Should fix | Scale evidence | No repeatable scale/performance harness or recorded 10/50/100-repository baseline was identified in the reviewed test inventory. | Performance claims and practical workspace limits are currently unsubstantiated. | Add a disposable local-repository benchmark procedure and record measurements before optimizing. |
| Pending audit | CI inventory | Initial GitHub code searches did not surface workflow files, but search results alone do not prove the workflow directory is absent. | CI triggers and potential automation costs cannot yet be stated conclusively. | Inspect the exact repository tree/workflow directory before making a CI recommendation. |

### Audit boundaries and cautions

- This is a source-level review, not a completed security penetration test.
- No PowerShell command or Pester test was executed by the assistant in the user's Windows environment.
- Do not change repository-boundary semantics until tests establish the intended treatment of junctions, symlinks, and linked worktrees.
- Any fix must preserve valid Git worktrees and the existing no-destructive-operation policy.


## 11. Implementation progress — first hardening batch

**Branch:** `feature/m4-release-hardening`
**Verification target:** fetch the current `feature/m4-release-hardening` HEAD before running the commands below; results must be recorded against that exact SHA.

Implemented in the current branch (runtime verification pending):
- Settings and repository-registry JSON are now read explicitly as UTF-8.
- `workspace.recursiveDiscovery` now rejects non-boolean JSON values instead of coercing them.
- Workspace containment checks reject existing reparse-point segments beneath the configured workspace for registry paths.
- Automatic discovery skips reparse-point directories.
- History retention rechecks that each deletion candidate is still a regular non-reparse-point file immediately before deletion.
- CLI and integration test helpers now launch the same PowerShell edition as the current Pester host, so a Pester run under PowerShell 7 exercises the entry point under PowerShell 7.
- Added regression cases for invalid discovery booleans, UTF-8 non-ASCII workspace paths, and junction-based workspace escapes/discovery.
- Added `tests/Measure-GWM.Scale.ps1` for disposable 10/50/100 repository Scan measurements.
- Updated README, configuration, security, roadmap, test plan, and compatibility documentation.

### Verification status for this batch

- Source-level review performed on the changed code and test additions.
- No PowerShell runtime is available in the assistant execution environment; no PowerShell parser, Pester suite, manual Windows scenario, or benchmark was executed by the assistant.
- The previous 93/93 M3 result is historical evidence only and does not verify this M4 branch.
- The junction regression test uses Windows `mklink /J`; it must be run on Windows.
- PowerShell 5.1 and PowerShell 7 results remain pending against the exact branch commit.

### Required next verification

On Windows PowerShell 5.1 / Pester 3.4.0:
```powershell
$PSVersionTable
(Get-Command Invoke-Pester).Source
Invoke-Pester .\\tests
git diff --check
```

On PowerShell 7 with Pester installed:
```powershell
$PSVersionTable
(Get-Command Invoke-Pester).Source
Invoke-Pester .\\tests
git diff --check
```

Run the scale harness separately on at least one runtime:
```powershell
.\\tests\\Measure-GWM.Scale.ps1
```

Capture the exact commit SHA tested and the output from each runtime. If any test fails, retain the full failure output; do not merge or claim M4 verification until the affected issues are fixed and rerun.


## 12. User-run verification results — 2026-11-28

**Exact tested code/test SHA:** `481e8f84b95380be9876269759149a643f23ecc8`
**Latest branch HEAD before this administrative update:** `514f13e60ab5b3a843071476a0cbf2cd0832953d` (documentation-only commits after the tested code/test SHA)
**Environment:** Windows PowerShell 5.1.26100.9818 (Desktop), Pester 3.4.0, Git 2.45.1.windows.1.

### Full regression suite

Command: `Invoke-Pester .\\tests`

| Result | Count |
|---|---:|
| Passed | 98 |
| Failed | 0 |
| Skipped | 0 |
| Pending | 0 |
| Inconclusive | 0 |
| Duration | 89.66 seconds |

The user also ran `git diff --check main...HEAD`; it completed without reported errors.

This is a successful full-suite verification for the exact code/test SHA above. Subsequent branch commits through `514f13e` changed documentation only; no code or test files changed after the verified SHA. It supersedes the historical M3 93-test result for this M4 checkpoint, but does not verify PowerShell 7.

### Scale benchmark

Command: ` .\\tests\\Measure-GWM.Scale.ps1` (without the leading display space).

| Repositories | Wall clock | Report duration | Exit code | Needs attention | Failed |
|---:|---:|---:|---:|---:|---:|
| 10 | 3,048 ms | 2,517 ms | 1 | 10 | 0 |
| 50 | 12,417 ms | 11,771 ms | 1 | 50 | 0 |
| 100 | 22,901 ms | 22,253 ms | 1 | 100 | 0 |

Benchmark fixture repositories are initialized locally without configured upstreams. GWM therefore correctly reports each repository as needing attention; exit code 1 is the attention/warning outcome, not a benchmark execution failure. All report counts matched the requested repository counts and all three runs recorded zero failed repositories.

The measurements are a single run on one machine and are preliminary. They suggest approximately linear Scan growth from 10 to 100 repositories, but are not sufficient to establish a formal performance limit or justify optimization. Repeat measurements under comparable conditions before setting performance targets.

### PowerShell 7 availability

PowerShell 7 is not installed or available in the user's current environment. Its compatibility remains unverified and is not a blocker for continued Windows PowerShell 5.1 hardening. Do not claim PowerShell 7 support until it is tested on an actual PowerShell 7 runtime.

### Packaging verification — user-run

- Full Pester suite including `tests/GWM.Packaging.Tests.ps1`: 98 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 89.66 seconds.
- Package builder completed successfully and produced `dist/GWM-portable.zip` plus its SHA-256 sidecar.
- Package SHA-256: `8de6c9967117546cc73a348f9ab559db364a48e58919b9faf2cbfd0dabb5f046`.
- ZIP entry listing was inspected; expected launcher, source, config template, and docs were present with Windows ZIP path separators.
- Package was extracted to a temporary directory whose path contains spaces. `GWM\Start-GWM.cmd -Help` completed successfully.
- Initialization/no-overwrite passed from the extracted package in a clean temporary directory. The first Initialize created `config/settings.json`; the second refused to overwrite it, and a deliberately changed marker value remained intact.
- Scan passed from the extracted package against one disposable local Git repository in a temporary workspace. The CLI discovered and selected one repository, classified it `NEEDS_ATTENTION` because no upstream was configured, and reported zero failed repositories and no output warnings. Exit code `1` was expected for the attention state.
- `reports/latest-scan.json` and `reports/latest-scan.html` were created. The JSON report recorded one discovered/selected repository, `Failed: 0`, and the expected no-upstream reason.
- Before/after Git checks confirmed the repository HEAD remained `87e7f19ee3e658ac8eca2bec7096637f6815c3ff` and the working tree remained clean. This verifies the extracted-package Scan path did not mutate the disposable repository.

### M4 verification closeout and remaining release gates

- The planned clean-package Help, Initialize/no-overwrite, and Scan smoke tests are complete and passed from the extracted portable ZIP.
- The latest documentation sync was verified by the user with `git diff --check main...HEAD` (no output) and `git status --short --branch` (clean, up to date) at commit `514f13e60ab5b3a843071476a0cbf2cd0832953d`.
- Windows PowerShell 5.1 is the verified runtime. PowerShell 7 remains unverified; no support claim is made.
- The 10/50/100 scale results are preliminary single-run measurements, not formal performance limits.
- Before merge/release, perform the final branch diff/status review and decide whether the documented PS7 limitation is acceptable. Merge, release tagging, and publication remain separate actions requiring explicit user approval.

## 13. Final-review corrections — 2026-11-28

The final branch review identified two documentation/release-hardening gaps and implemented the following corrections:

- The package builder now creates the ZIP and SHA-256 sidecar in a unique staging directory on the destination volume. Existing output artifacts are not moved or replaced until both staged artifacts have been created.
- With `-Force`, existing artifacts are moved to staging as backups before promotion. If promotion fails, the builder attempts to remove partial new outputs and restore the previous artifacts. If rollback itself fails, the staging directory is deliberately preserved and its path is included in the error so the backups are not silently deleted.
- The package builder refuses output paths occupied by directories.
- Packaging tests now cover successful forced replacement with a matching checksum and preservation of existing artifacts when source validation fails.
- The verification table and next-action section above have been reconciled with the completed clean-extract Help, Initialize/no-overwrite, and Scan smoke tests.

**Verification status:** These final-review code and test changes have not yet been executed in the user's Windows PowerShell environment. The prior 98/98 result and package SHA in Section 12 refer to the earlier builder/test revision and must not be represented as verification of these latest changes. Rerun the focused packaging tests and full suite, then rebuild and smoke-test the package before merge consideration.