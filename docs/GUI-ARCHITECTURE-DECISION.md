# GUI Architecture Decision

- **Status:** Selected for the GUI MVP
- **Date:** 2026-11-29
- **Baseline:** GWM v1.0.0
- **Runtime baseline:** Windows PowerShell 5.1 on Windows 10/11
- **Decision owner:** Project maintainer; technology selection delegated to the assistant and accepted as the P1 recommendation

## Context

GWM is an existing PowerShell CLI with a shared core module and a normalized JSON run report. The GUI must remain an optional presentation layer, preserve the CLI, reuse existing Scan/Sync behavior, remain portable-first, and add no mandatory third-party runtime dependency.

The current configuration contract defines one workspace.root per GWM project configuration. The CLI already supports -ProjectRoot to select a GWM configuration root.

## Options considered

| Option | Benefits | Costs / risks | Assessment |
|---|---|---|---|
| Windows Forms on .NET Framework | Available with Windows PowerShell 5.1; straightforward controls and event handling | Less suitable for a dashboard with richer layout and data presentation; styling/layout can become imperative | Viable, but not the best fit for the intended dashboard |
| WPF on .NET Framework | Available to the existing Windows PowerShell 5.1 runtime; XAML separates layout from behavior; built-in data binding, DataGrid, layout, and accessibility features | Requires an STA UI thread and careful UI/background-process coordination | **Selected** |
| WinUI / modern .NET desktop | Modern Windows UI capabilities | Adds a separate .NET desktop runtime/build/packaging path and more integration work than this small PowerShell utility needs | Rejected for the current scope |
| External web/Electron-style shell | Flexible web UI and broad component ecosystem | Adds runtime/dependency/packaging weight and duplicates more application infrastructure | Rejected for the current Windows-first portable MVP |

## Decision

Use **WPF hosted by Windows PowerShell 5.1** for the first GUI.

- Add a separate GUI entry point and launcher; do not change the existing CLI launcher's behavior.
- Launch the GUI process in STA mode as required by WPF.
- Keep WPF/XAML presentation code separate from GWM core logic.
- Execute Scan and Sync through the existing CLI entry point in a child PowerShell process. Do not reimplement Git commands or Sync eligibility in UI event handlers.
- Run the CLI in a background PowerShell job that launches a hidden child PowerShell 5.1 process; capture stdout/stderr and consume the existing normalized JSON report for repository rows, summaries, and outcomes. A successful Sync is followed by a read-only Scan to refresh the displayed state.
- Disable duplicate Scan/Sync actions while an operation is running. Sync must show a clear pre-operation confirmation and must never be triggered by opening the GUI or refreshing the display.
- Do not expose a cancel action in the MVP. Prevent closing the window while an operation is running. If the process is externally terminated, treat its result as incomplete and require a fresh Scan before another Sync.
- Reuse existing JSON history artifacts for lightweight recent-run history where practical.
- Keep settings display/read access basic and validated. Do not create a second configuration format.

## Workspace scope

The current configuration model has one workspace root. Multi-workspace profiles would require a new configuration contract and migration/selection behavior. Therefore, the MVP uses the configured workspace only. Revisit workspace switching after real use demonstrates a need; do not add a profile system now.

## MVP data requirements

The repository list should show:
- Repository name
- Current branch
- Working-tree status
- Ahead/behind counts
- Last commit summary (subject and timestamp where available)
- Sync eligibility
- Attention reason

The shared core state now exposes last-commit subject/timestamp and Sync eligibility/reason alongside branch, HEAD SHA, dirty state, upstream, ahead/behind, classification, and recommended action. The CLI report serializes these fields for the GUI. Keep all Git inspection and eligibility logic in the core.

## Packaging

- Portable-first distribution.
- GUI launcher starts Windows PowerShell 5.1 with -STA.
- Keep the current CLI launcher and package workflow intact.
- No installer in the MVP unless a concrete distribution issue justifies it.
- Do not claim PowerShell 7 support.

## Current implementation shape

- `scripts/GWM.Gui.ps1` hosts the WPF dashboard and reads only the normalized CLI report for repository data.
- `Start-GWM-GUI.cmd` starts Windows PowerShell 5.1 with `-STA`.
- `scripts/Build-GWM.Package.ps1` includes the optional GUI launcher and script in the portable archive allowlist.
- The GUI does not scan automatically at startup. Scan is an explicit user action; Sync remains disabled until a Scan has completed and always requires confirmation.
- A Sync operation refreshes the view with a subsequent read-only Scan; recent JSON history is read from the existing report history directory.

## Verification requirements

- Existing full Pester suite remains green on Windows PowerShell 5.1.
- Add tests for any new core/report fields and process/argument construction where practical.
- Verify GUI startup, workspace display, Scan, empty workspace, error handling, Sync confirmation, Sync result rendering, and operation history on Windows.
- Verify GUI does not perform Git operations independently and does not mutate repositories during startup or Scan.
- Verify the CLI still works with the GUI absent.
- Smoke-test the portable package from a clean extracted directory.
- Bind test evidence to the exact commit and environment. Do not mark GUI technically verified until the Windows GUI scenarios are run.

## Consequences and follow-ups

- The GUI is a separate optional entry point over the existing CLI/core.
- A child-process boundary adds some process startup and report-file coordination, but materially reduces coupling and protects CLI behavior.
- The first version favors reliable completion/results over granular per-repository live progress.
- Multi-workspace profiles, installer packaging, PowerShell 7, and advanced GUI customization remain out of scope.
