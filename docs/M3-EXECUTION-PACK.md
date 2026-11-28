# M3 — Workflow & Usability Execution Pack

**Status:** Implementation in progress; local verification pending.  
**Branch:** `feature/m3-workflow-usability`  
**Base:** `98c79e3e9de62ee0d828cff0b40c766610de2dd4`  
**Current implementation checkpoint:** `5a0c684a0bbc2e7a3de244c6a75277dfb5a79ba0`

## Accepted CLI contract

- Default operation remains Scan; without `-Repository`, all discovered repositories are processed.
- `-Repository` accepts one or more comma-separated repository names for Scan and Sync.
- Matching is exact and case-insensitive. Empty, duplicate, unknown, and ambiguous selections fail closed.
- The entire selection is validated before any repository Git command is invoked.
- Scan remains offline and read-only. Sync remains explicit and fast-forward-only.
- `-Initialize` copies `config/settings.example.json` to `config/settings.json` and never overwrites an existing file. The user must edit `workspace.root` before Scan or Sync.
- `-OpenRepository <name>` opens exactly one selected repository using the VS Code `code` CLI. It is independent from Scan and Sync; no auto-open or mass-open.
- `-Help` works without loading configuration.
- Existing exit-code contract remains: 0 success, 1 attention/optional output warning, 2 failure/startup/configuration/required-output failure.

## Implemented

- Selective repository resolver with case-insensitive duplicate detection and ambiguity handling.
- CLI parsing for comma-separated repository names.
- All-target preflight before Scan/Sync Git operations.
- Report metadata distinguishes discovered count, selected count, and selected names; legacy `RepositoryCount` remains the number of result rows.
- HTML report exposes selection metadata.
- Safe configuration initialization, actionable missing-settings/workspace guidance, and removal of unused `fetchPrune` and VS Code toggle settings from the example.
- Explicit VS Code opening and configuration-independent help.
- README, specification, architecture, configuration, roadmap, and test-plan updates.

## Tests added; execution pending

- `tests/GWM.Selection.Tests.ps1`: selection matching, ordering, invalid/duplicate/ambiguous names, and report metadata.
- `tests/GWM.Cli.Tests.ps1`: Help without settings, initialization, no-overwrite behavior, parameter conflict, and VS Code CLI invocation through a stub.
- `tests/GWM.Integration.Tests.ps1`: invalid-selection preflight (Git trace), selective Scan, comma-separated selection, and selective Sync preserving unselected repositories.

## Required verification before PR or merge

Run on the Windows development workspace using the supported baseline:

```powershell
Invoke-Pester .\tests
git diff --check
git status --short --branch
```

Record the exact branch SHA, PowerShell version, Pester version, and test results. Also manually verify:
- Help works when settings are missing.
- Initialization preserves an existing settings file and the generated template can be edited and used.
- VS Code opens the requested repository only; confirm the real installed `code` CLI behavior.
- Scan remains offline/read-only and Sync retains all M1/M2 safety boundaries.
- JSON and HTML reports correctly show discovered/selected counts and selected names.

PowerShell 7 compatibility, CI, and release readiness are not claimed. Do not create a review-ready PR or merge until applicable local verification and final diff review are complete.
