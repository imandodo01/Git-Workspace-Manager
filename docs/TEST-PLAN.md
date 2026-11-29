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

### Current user-reported verification checkpoint — 2026-11-28

The user ran the following commands after removing temporary diagnostic output:

| Command | Result | Environment |
|---|---|---|
| `Invoke-Pester .\tests\GWM.Integration.Tests.ps1` | 22 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive; 44.05 seconds | Windows PowerShell 5.1 / Pester 3.4.0 |
| `Invoke-Pester .\tests` | 77 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive | Windows PowerShell 5.1 / Pester 3.4.0 |
| `git diff --check` | No output; no whitespace errors reported | Local feature branch |

These are user-reported local results. The assistant did not execute PowerShell/Pester in the user's Windows environment. No CI pass is claimed for this checkpoint.

### CLI integration coverage

`tests/GWM.Integration.Tests.ps1` now exercises the integrated Scan/Sync output pipeline, including:
- Scan remains offline and does not fetch or update the working branch.
- Sync performs a verified fast-forward update only when eligible.
- Default latest JSON, history, HTML, and per-run log artifacts are written from one run envelope.
- JSON-only reporting works with history and logging disabled and creates no unwanted HTML/history/log artifacts.
- Optional HTML output failure returns exit code 1 while preserving repository results.
- Required latest JSON failure returns exit code 2 and preserves the repository result and unrelated sentinel file.
- Repository failure exit code 2 takes precedence over an optional HTML output warning.

The full suite also includes module tests for report contracts, HTML encoding/rendering, history naming and retention, atomic latest writes, logging redaction/allowlisting/retention, and configuration defaults/validation.

### Current M2 acceptance boundary

Automated integration and full-suite verification are complete for the tested local branch state. Manual offline inspection of Scan and Sync HTML passed: both reports rendered correctly, with readable long text, Unicode, paths, and repository names, and no observed external dependencies. Empty-result behavior was not explicitly verified.

PowerShell 7 compatibility and CI status are not claimed by this checkpoint. The final branch diff and Git status must also be reviewed before commit/merge.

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


## 9. M3 workflow verification

- Verify selective Scan and Sync process only the exact selected repositories.
- Verify all selected names are validated before any Git operation; invalid, duplicate, and ambiguous selections fail closed.
- Verify reports distinguish discovered and selected repository counts and preserve the legacy repository result count.
- Verify initialization creates settings from the example and never overwrites an existing file.
- Verify Help works when settings are missing or invalid.
- Verify VS Code opening targets exactly one repository, does not invoke Scan or Sync, and gives an actionable error when `code` is unavailable.
- Verify incompatible parameter combinations return a non-zero exit code.


## 10. M4 release-hardening verification

### Runtime compatibility
- Run `Invoke-Pester .\\tests` under Windows PowerShell 5.1 / Pester 3.4.
- Run the same suite under the selected PowerShell 7 version with a compatible Pester version.
- Entry-point integration helpers must launch the same PowerShell edition as the current test host.
- Record OS build, architecture, PowerShell, Pester, and Git versions against the exact tested commit.
- Exercise Help, Initialize/no-overwrite, Scan, selective Scan, and VS Code CLI behavior in each claimed runtime where applicable.
- Invoke `Start-GWM.cmd` separately to verify the Windows PowerShell launcher contract; direct `pwsh -File scripts/GWM.ps1` verifies PowerShell 7 behavior.

### Configuration and workspace boundary
- Reject non-boolean `workspace.recursiveDiscovery` values.
- Read UTF-8 settings/registry files containing non-ASCII paths consistently.
- Reject registry paths that cross a junction or symbolic-link segment beneath the workspace.
- Do not descend into reparse-point directories during automatic discovery.
- Keep the configured workspace root itself as the explicit trust boundary.

### Artifact retention
- Preserve unrelated files, directories, malformed names, and reparse points.
- Revalidate a retention candidate as a regular non-reparse-point file immediately before deletion.
- Verify zero retention remains a no-op.

### Scale measurement
Use the opt-in disposable benchmark:

```powershell
.\\tests\\Measure-GWM.Scale.ps1
```

The default run measures 10, 50, and 100 local repositories. It creates isolated repositories and configuration under a unique temporary directory, runs Scan only, validates report counts, emits JSON measurements, and removes only its own temporary fixture. It does not use the configured live workspace or perform network fetches. Record machine/runtime/Git details with the output; compare results only across reasonably comparable environments.

### CI cost and triggers
- Inspect the exact workflow inventory and repository Actions settings before adding or triggering automation.
- Prefer local verification first.
- Do not introduce push, pull-request, schedule, or recurring triggers without reviewing expected run frequency and obtaining required cost approval.
- If a workflow is accepted, keep the matrix minimal and bind each result to its tested SHA.


## 8. Optional WPF GUI verification — pending local Windows execution

Automated report-lifecycle contract coverage is in `tests/GWM.GuiReports.Tests.ps1`. It checks fresh versus stale report identity, schema, mode, workspace, timestamp, and count consistency. These helper tests do not replace WPF process-lifecycle or manual Windows verification.

The optional GUI is hosted by Windows PowerShell 5.1 and launched through `Start-GWM-GUI.cmd`. The following scenarios require manual verification on Windows; static inspection and CLI tests do not establish WPF runtime correctness.

1. Launch from a clean extracted portable package with a valid `config/settings.json`; verify the window opens in STA without running Scan or Sync automatically.
2. Launch with missing/invalid settings; verify a clear startup error and no repository operation.
3. Run Scan; verify the UI remains responsive, displays the configured workspace, repository count, branch, status, ahead/behind, last commit, Sync eligibility, and actionable reason.
4. Scan an empty workspace; verify a clear zero-repository state and no exception.
5. Verify dirty, ahead, diverged, detached, no-upstream, and invalid repositories are shown as not Sync eligible.
6. Verify Sync is disabled before Scan and is enabled after a completed Scan.
7. Start Sync and choose No; verify no Sync process starts and repository state remains unchanged.
8. Start Sync and choose Yes; verify the existing CLI performs the operation, then a read-only Scan refreshes the dashboard.
9. Verify a repository needing attention or a failed repository remains visible with the CLI's reported outcome and reason.
10. Verify duplicate Scan/Sync actions are disabled while a run is active and the window cannot close during an active operation.
11. Verify latest HTML report and recent JSON history entries can be opened.
12. Verify Settings opens only the existing local settings file and does not silently rewrite it.
13. Verify the original `Start-GWM.cmd` CLI works when the GUI files are absent.
14. Rebuild the portable ZIP and smoke-test both launchers from a clean extracted directory.

Do not mark these manual checks complete until the user reports the actual Windows PowerShell 5.1 / Windows 10 or 11 results.
