# Test Plan

## 1. Strategy

Use Pester for PowerShell unit and integration tests if available and appropriate. Do not make a third-party module a runtime dependency. Integration tests must create disposable local Git repositories and bare remotes in temporary directories, with cleanup limited to those test-owned directories.

## 2. Unit test areas

- Configuration parsing, defaults, validation, and invalid JSON.
- Workspace path normalization and boundary enforcement.
- Repository discovery, exclusions, nested repositories, and duplicates.
- Git process invocation, exit-code handling, and output capture.
- Porcelain status parsing, including staged, unstaged, renamed, deleted, and untracked files.
- Branch, upstream, ahead/behind, and detached-HEAD inspection.
- Secret-bearing remote URL redaction.
- HTML encoding and JSON serialization.
- Status classification, sync eligibility, and recommended actions.
- Repository-state snapshot comparison for race detection.

## 3. Integration scenarios

Create a bare remote and local clones in a disposable test root. Simulate:
1. Clean and already up to date.
2. Remote receives one commit; local is behind after fetch.
3. Local-only commit (ahead).
4. Remote-only commit (behind).
5. Local and remote commits diverge.
6. Staged modification.
7. Unstaged modification.
8. Untracked file.
9. Detached HEAD.
10. Missing upstream.
11. Fetch failure or unavailable remote.
12. Multiple repositories where one fetch fails and another succeeds.
13. Fetch preserves staged, unstaged, and untracked working-tree contents.
14. Remote URLs containing credentials are redacted from fetch results.
15. Fast-forward-only update rejection.
16. Repository state changes between inspection and update.
17. Paths and branch names containing HTML-sensitive characters.

### Current automated coverage — M1

The user confirmed **41 passed, 0 failed** on Windows PowerShell 5.1 with Pester 3.4.0 after the two no-upstream regression tests were added.

- `tests/GWM.Core.Tests.ps1`: classification unit tests.
- `tests/GWM.Integration.Tests.ps1`: repository state inspection, JSON report, race and diverged-history checks, offline Scan, explicit Sync success, dirty-work preservation, and Sync failure exit handling.
- `tests/GWM.Safety.Tests.ps1`: URL redaction, sync eligibility, state snapshot comparison, fetch failure isolation, fetch preservation, and credential redaction.
- `tests/GWM.Sync.Tests.ps1`: guarded fast-forward success, up-to-date no-op, dirty preservation, ahead/diverged rejection, detached/no-upstream preflight (including when the configured remote is absent), fetch failure, configured-remote/upstream mismatch, and per-repository failure isolation.

The assistant performed static source and test review; it did not execute PowerShell or Pester in the user's Windows environment. GitHub reported no CI workflow run or commit status check for the M1 merge commit.

### Current automated coverage — M2-A

The user confirmed `Invoke-Pester .\tests` completed with **45 passed, 0 failed, 0 skipped** in 64.4 seconds on the current Windows PowerShell / Pester environment. This includes the four shared report contract tests in `tests/GWM.ReportingContract.Tests.ps1`.

M2-B HTML renderer tests have been authored in `tests/GWM.Reporting.Tests.ps1`, but have not yet been executed. The renderer module is not yet wired into the CLI; that integration belongs to M2-E.

## 4. Safety assertions

For dirty and diverged repositories:
- Working-tree file contents remain byte-for-byte unchanged.
- Local commits remain reachable.
- No merge or rebase is initiated.
- No stash is created.
- No branch is reset or force-updated.

For fetch:
- Only the configured remote is fetched.
- Pruning is disabled.
- A fetch failure for one repository does not stop independent repositories.
- Working-tree and index contents remain unchanged.
- Credential-bearing URL data is not exposed in returned diagnostics.

For the guarded fast-forward executor:
- Only a clean, attached branch with an unambiguous upstream and a strictly behind-only relationship is eligible.
- Repository state is rechecked immediately before update.
- The update uses fast-forward-only semantics.
- Resulting HEAD equals the fetched upstream commit.
- No local files are unexpectedly modified.
- The result is classified UPDATED only after verification.

## 5. Command behavior

- Start-GWM.cmd defaults to Scan and must not fetch or mutate repositories.
- Start-GWM.cmd -Mode Sync is the only initial command path that fetches and fast-forwards.
- Sync writes `reports/latest-sync.json`; Scan writes `reports/latest-scan.json`.
- Sync exit codes: 0 all repositories updated/current, 1 at least one needs attention, 2 at least one repository fails.

## 6. M2 verification status — Reporting & Observability

### User-reported automated checkpoints

The following are successive full-suite results reported by the user during M2 development. Each result applies to the branch state tested at that checkpoint, not automatically to later commits.

| Checkpoint | Scope added by that stage | Full-suite result |
|---|---|---|
| M2-A | Shared report contract tests | 45 passed, 0 failed, 0 skipped; 64.4 seconds |
| M2-B | HTML renderer tests | 51 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 64.45 seconds |
| M2-C | History/path/retention tests | 60 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 62.72 seconds |
| M2-D | Logging/redaction/retention tests | 67 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 62.47 seconds |
| M2-E1 | Configuration validation tests | 72 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 64.3 seconds |

A PowerShell parser check was also reported as `Parser OK` after the E1 module-tail repair. The latest 72-test output did not include the exact PowerShell and Pester versions; do not attribute a specific runtime version to that checkpoint without fresh evidence. Earlier M1 evidence is explicitly recorded as Windows PowerShell 5.1 / Pester 3.4.0.

The assistant did not execute these commands in the user's Windows environment. These are user-reported results. No CI pass is claimed for the current M2 branch.

### Module-level test coverage now present

- `tests/GWM.ReportingContract.Tests.ps1`: shared report envelope and summary contract.
- `tests/GWM.Reporting.Tests.ps1`: HTML structure, hostile-text encoding, empty state, Unicode/long paths, write failure, and invalid envelope.
- `tests/GWM.History.Tests.ps1`: history naming, immutable writes, atomic latest output, path boundaries, and constrained retention.
- `tests/GWM.Logging.Tests.ps1`: enabled/disabled logging, redaction, allowlisted event data, and cross-mode chronological retention.
- `tests/GWM.Configuration.Tests.ps1`: defaults, normalized settings, path boundaries, supported formats, strict booleans, and retention validation.

### Remaining M2 verification

- **CLI integration:** `scripts/GWM.ps1` has not yet wired the HTML, history, or logging modules into Scan/Sync.
- **Exit-code contract:** define and test precedence for repository failures versus required/secondary artifact failures.
- **End-to-end integration:** run Scan and Sync using disposable local Git repositories and temporary ProjectRoot/output paths; never use the configured real workspace.
- **Failure isolation:** prove output failures preserve repository results, are visible, and cannot produce a false-success process result.
- **HTML manual check:** open integrated Scan/Sync HTML with network disconnected; inspect long text, Unicode, and empty results.
- **Retention manual/integration checks:** confirm latest artifacts and unrelated sentinel files survive; only eligible GWM-owned direct-child files are pruned.
- **Compatibility:** rerun the full suite on the oldest supported Windows PowerShell 5.1 environment with exact Pester version recorded; test PowerShell 7 where available.
- **Final regression:** inspect final diff and ensure tests do not touch the configured real workspace.

## 7. Manual verification

- Run launcher by double-click.
- Run entry point from PowerShell 5.1 and PowerShell 7 where available.
- Open generated HTML reports in a local browser with network disconnected.
- Confirm long repository lists and long error/recommended-action text remain readable.
- Verify behavior with paths containing spaces and non-ASCII characters.
- Verify logging disabled and enabled using temporary output directories.

## 8. Release gate

Do not call an MVP release-ready until:
- All automated tests pass in the supported PowerShell environment.
- The safety assertions pass.
- Configuration examples match implementation.
- README setup and usage instructions are accurate.
- No personal paths, credentials, or machine-specific repository lists are tracked.
- Final diff and Git status have been reviewed.
