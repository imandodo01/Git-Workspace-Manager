# Compatibility Matrix

## Support policy

- Project: Git Workspace Manager (GWM)
- Last reviewed: 2026-11-28
- Compatibility owner: Project maintainer
- Support policy: Windows-first. Windows PowerShell 5.1 is the minimum compatibility target. PowerShell 7 is a desired compatibility target but remains unverified until M4 evidence is recorded.

## Runtime and platform matrix

| Component | Supported version(s) | Minimum version | Tested version(s) | Verification evidence | Status / notes |
|---|---|---|---|---|---|
| Operating system | Windows 10/11 (initial target) | Windows 10 | Windows version not recorded in the M3 checkpoint | M3 local test report records PowerShell version only | Target documented; OS version evidence incomplete |
| PowerShell | Windows PowerShell 5.1 | 5.1 | 5.1.26100.9818 | User-reported M3 full suite: 93 passed, 0 failed, 0 skipped; Pester 3.4.0 | Baseline test evidence; rerun on M4 branch before release |
| PowerShell | PowerShell 7 | To be decided after verification | None recorded | None | Desired compatibility; not verified |
| Git for Windows | Installed Git CLI on PATH | To be established | Version not recorded | None in M3 checkpoint | Required dependency; exact tested version to record in M4 |
| Pester | Test-only dependency; not a runtime dependency | 3.4-compatible syntax currently used | 3.4.0 | User-reported M3 full suite | Baseline evidence; PowerShell 7 test compatibility to verify |
| VS Code CLI | Optional, only for `-OpenRepository` | N/A | Version not recorded | M3 manual opening test passed | Optional integration; exact version to record if included in release matrix |

## Key dependency constraints

| Dependency | Version constraint | Reason / compatibility note | Verification |
|---|---|---|---|
| Git CLI | Installed and available on PATH | GWM delegates repository operations to Git | M4 pending |
| PowerShell | Windows PowerShell 5.1 minimum | Project-local AGENTS.md requires maintaining PS 5.1 compatibility | M3 baseline only |
| Pester | Pester 3.4-compatible test syntax | Existing tests use legacy Should syntax | M3 baseline only |
| VS Code CLI | Optional | Required only for explicit editor opening | M3 manual check; version not recorded |

## Verification rules

- A supported environment is not necessarily a tested environment.
- Record exact runtime, OS, architecture, and dependency versions for meaningful test runs.
- Test the oldest supported PowerShell runtime before release.
- PowerShell 7 must not be listed as supported until the full suite and relevant manual CLI scenarios pass.
- Bind each result to the exact tested commit SHA.
- Do not infer PowerShell 7 support from Windows PowerShell 5.1 results.

## Known limitations

- M3 did not verify PowerShell 7 compatibility.
- The M3 verification record did not capture the Windows OS build or Git version.
- No CI verification is recorded at the M4 baseline.
- Package validation has not been performed.

## Change history

| Date | Change | Evidence / reason |
|---|---|---|
| 2026-11-28 | Initial matrix | Created for M4; records existing M3 evidence and explicit verification gaps |
