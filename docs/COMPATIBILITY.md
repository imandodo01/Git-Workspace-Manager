# Compatibility Matrix

## Support policy

- Project: Git Workspace Manager (GWM)
- Last reviewed: 2026-11-28
- Compatibility owner: Project maintainer
- Platform direction: Windows-first; Windows 10/11 is the initial target.
- Verified runtime: Windows PowerShell 5.1.
- PowerShell 7: desired compatibility, but unverified. Do not infer support from Windows PowerShell results.

## Runtime and platform matrix

| Component | Target / minimum | Tested version(s) | Evidence | Status / notes |
|---|---|---|---|---|
| Operating system | Windows 10/11 | Exact OS edition/build not separately recorded in M4 closeout | User-run Windows PowerShell 5.1.26100.9818 session | Windows target documented; record OS details in a future environment-specific test |
| PowerShell | Windows PowerShell 5.1 minimum | 5.1.26100.9818 | 100 Pester tests passed, 0 failed on tested branch HEAD `549b5001ebc02e1bb0c7be620bcc20e442afd06b`; Pester 3.4.0 | Verified on this M4 code/test revision |
| PowerShell | PowerShell 7 | Not tested | No PowerShell 7 runtime was available in the user's test environment | Unverified; no support claim |
| Git for Windows | Installed Git CLI on PATH | 2.45.1.windows.1 | Recorded in the M4 test environment | Verified as the Git version present during the test session |
| Pester | Test-only dependency | 3.4.0 | 100 full-suite tests passed locally and in GitHub Actions PR run #46160218506 | Verified with Windows PowerShell 5.1 |
| VS Code CLI | Optional; used only for explicit `-OpenRepository` | Exact version not recorded | M3 manual VS Code opening check passed | Optional integration; exact version not part of M4 gate |

## Verification rules

- A target or supported environment is not necessarily a tested environment.
- Record exact runtime, OS, architecture, and dependency versions for meaningful test runs.
- Bind each result to the exact tested commit SHA.
- Do not infer PowerShell 7 support from Windows PowerShell 5.1 results.
- Re-run the full suite on any runtime added to the supported matrix before making a compatibility claim.

## Known limitations

- PowerShell 7 compatibility remains unverified.
- The exact Windows OS edition/build and architecture were not separately captured in the M4 closeout.
- A Windows PowerShell 5.1 / Pester 3.4.0 PR-validation workflow was merged through [PR #11](https://github.com/imandodo01/Git-Workspace-Manager/pull/11); both hosted runs passed 100 tests with 0 failures and 0 skips. The workflow now uses `actions/checkout@v7` (Node.js 24), merged through [PR #12](https://github.com/imandodo01/Git-Workspace-Manager/pull/12). Its hosted run [#46161521916](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46161521916) also passed 100 tests with 0 failures and 0 skips.
- The scale measurements are one preliminary run on one machine, not a formal performance guarantee.
- The portable ZIP smoke test covered Help, Initialize, and Scan from an extracted copy. It did not establish a formal signed installer or a published release.

## M4 verification record

| Check | Result | Evidence |
|---|---|---|
| Full Pester suite | 100 passed, 0 failed | Windows PowerShell 5.1.26100.9818 / Pester 3.4.0; tested branch HEAD `549b5001ebc02e1bb0c7be620bcc20e442afd06b` |
| Packaging tests | 4 passed, 0 failed | Included in the full suite; packaging test file reported 4 passing tests |
| Diff check | Clean | `git diff --check main...HEAD` completed cleanly |
| Portable package | Rebuilt and smoke-tested | Extracted-package Help, Initialize, and Scan succeeded; HTML, JSON, and log artifacts generated |
| PowerShell 7 | Not tested | Runtime unavailable in the user's test environment |
| GitHub Actions PR validation | Passed (two runs) | Runs #46160218506 and #46160533879 on PR #11; Windows PowerShell 5.1 / Pester 3.4.0; each run passed 100 tests with 0 failures and 0 skips. Workflow merged to `main` in commit `d522a31744fd9f16eafc8576db272d15b956b632`. |

## Change history

| Date | Change | Evidence / reason |
|---|---|---|
| 2026-11-28 | Initial M4 matrix | Established explicit distinction between target and tested environments |
| 2026-11-28 | Final M4 closeout | Updated to 100/100 Pester tests, 4/4 packaging tests, package smoke-test result, exact tested branch SHA, and remaining PowerShell 7 limitation |
| 2026-11-28 | Initial CI validation | Added PR #11 workflow; both hosted Windows PowerShell 5.1 runs passed 100/100 tests. Workflow merged to `main`. |
| 2026-11-28 | CI runtime maintenance | PR #12 upgraded `actions/checkout` from `v4` to `v7` (Node.js 24 runtime); hosted run #46161521916 passed 100/100 tests, 0 skipped. |


## Optional GUI preview

The post-v1.0 WPF GUI is implemented as a development preview on the `feature/gui-mvp` branch. It is intended for Windows 10/11 with Windows PowerShell 5.1 and WPF/.NET Framework components available. This is a target environment, not yet verified GUI support: startup, rendering, process invocation, operation behavior, and portable-package smoke tests remain pending local Windows execution. The published v1.0.0 release remains CLI-only.
