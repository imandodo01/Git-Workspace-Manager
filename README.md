# Git Workspace Manager (GWM)

A small, portable, Windows-first utility for safely inspecting and synchronizing multiple Git repositories from one configured workspace.

GWM reduces repetitive repository maintenance without hiding Git state or taking control away from the developer. It updates repositories that are safe to fast-forward and produces actionable reports for anything requiring human attention.

## Status

**GWM v1.0.0 is released.** The first stable GitHub Release was published on 2026-11-28: [GitHub Release v1.0.0](https://github.com/imandodo01/Git-Workspace-Manager/releases/tag/v1.0.0). Tag `v1.0.0` points to `b080dfc90c9636b080757d3d007e95b06d47e1c5` on `main`. The release includes `GWM-portable.zip` and `GWM-portable.zip.sha256`. M1–M4 are complete; the release does not claim PowerShell 7 compatibility.

- **M1 — Foundation:** complete. Safe multi-repository Scan and explicit guarded Sync are available. See the M1 history in [Product Roadmap](docs/ROADMAP.md).
- **M2 — Reporting & Observability:** complete and merged through PR #8. Scan and Sync produce the shared versioned JSON report, optional self-contained HTML, timestamped history, and privacy-filtered NDJSON logs. See [M2 Closeout](docs/M2-CLOSEOUT.md).
- **M3 — Workflow & Usability:** complete and merged through PR #9. Selective repository operations, safe initialization, explicit VS Code opening, and CLI help are available. See [M3 Execution Pack](docs/M3-EXECUTION-PACK.md).
- **M4 — Release & Hardening:** complete and merged through PR #10. The final Windows PowerShell 5.1 regression suite passed **100/100 tests**, including **4/4 packaging tests**. The portable package was rebuilt and smoke-tested from an extracted copy; Help, Initialize, and Scan succeeded and generated HTML, JSON, and log artifacts. See the canonical [M4 Execution Pack](docs/M4-EXECUTION-PACK.md) and [Compatibility Matrix](docs/COMPATIBILITY.md).

**Verified environments:** The M4 release-hardening suite passed locally on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0 / Git 2.45.1.windows.1 (tested M4 HEAD `549b5001ebc02e1bb0c7be620bcc20e442afd06b`). The PR-validation workflow passed on [PR #11](https://github.com/imandodo01/Git-Workspace-Manager/pull/11) (runs [#46160218506](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160218506) and [#46160533879](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160533879)), each with **100 passed, 0 failed, 0 skipped**. The checkout action was subsequently upgraded to `actions/checkout@v7` through [PR #12](https://github.com/imandodo01/Git-Workspace-Manager/pull/12), merged as commit `00a389cf1af089a5e9c2b1c783d865970dffdfdf`; its hosted run [#46161521916](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46161521916) also passed **100/100 tests**. PowerShell 7 remains unverified.

## Goals

- Manage repositories beneath one configurable workspace root.
- Discover repositories or use an explicit local registry.
- Inspect working-tree state, branches, upstreams, and local/remote divergence.
- Keep Scan offline and read-only.
- Fetch and fast-forward only when explicitly running Sync and all safety checks pass.
- Skip unsafe or ambiguous states rather than attempting automatic repair.
- Produce a canonical JSON report, optional self-contained HTML, immutable history artifacts, privacy-safe operational logs, and a concise terminal summary.
- Keep configuration, reports, and logs local to the user's machine.

## Non-goals

- Replacing Git or VS Code.
- Automatically resolving merge conflicts.
- Automatically committing, pushing, creating merge commits, resolving conflicts, rebasing, stashing, resetting, cleaning, or deleting user work.
- Managing credentials or changing Git authentication.
- Becoming a general development-environment manager.
- Integrating with DevEnv Manager in the initial scope.

## Requirements

- Windows 10/11 (initial target).
- Git for Windows available on PATH.
- Windows PowerShell 5.1 minimum tested runtime; PowerShell 7 compatibility remains unverified.
- No database, background service, or mandatory external module.

## Optional GUI (post-v1.0 preview)

A WPF desktop interface is being developed as an optional companion to the CLI. It uses the existing GWM CLI and report contract; it does not replace the CLI or add Git operations of its own. The GUI is not part of the v1.0.0 release and is not yet verified for distribution. On a development checkout, launch it with `Start-GWM-GUI.cmd` after initializing `config/settings.json`. The first Scan is manual; Sync remains disabled until a Scan has completed and always requires confirmation. The GUI currently targets the verified Windows PowerShell 5.1 environment; its Windows desktop behavior still requires local verification.

## Quick start

1. Clone the repository's `main` branch.
2. Run `.\\Start-GWM.cmd -Initialize` to create `config/settings.json` from the example template. This command never overwrites an existing settings file.
3. Set `workspace.root` to an existing workspace directory.
4. Leave `config/repositories.json` absent to use discovery mode; create it only when you want an explicit repository list.
5. Run a local-only scan:

   ```powershell
   .\\Start-GWM.cmd
   ```

6. When ready to update eligible repositories, explicitly run:

   ```powershell
   .\\Start-GWM.cmd -Mode Sync
   ```

7. Open one repository in VS Code only when explicitly requested:

   ```powershell
   .\\Start-GWM.cmd -OpenRepository Tymetry
   ```

   This action opens one repository and does not run Scan or Sync. Use `.\\Start-GWM.cmd -Help` to view usage without requiring configuration.

8. Optionally limit Scan or Sync to named repositories:

   ```powershell
   .\\Start-GWM.cmd -Mode Scan -Repository Tymetry
   .\\Start-GWM.cmd -Mode Scan -Repository Tymetry,Platforma
   .\\Start-GWM.cmd -Mode Sync -Repository Tymetry
   ```

   Repository names are matched exactly (case-insensitively). Unknown, duplicate, or ambiguous names are rejected before any repository Git operation. Without `-Repository`, GWM processes all discovered repositories.

9. Run tests with `Invoke-Pester .\\tests` (Pester 3.4-compatible syntax).

Scan is the default and does not fetch or change repositories. It compares local branches with the currently cached upstream tracking refs, so its result can be stale until a Sync fetch occurs. Sync fetches the configured remote and fast-forwards only eligible repositories.

## Safety model

- Scan is offline and read-only.
- Sync is an explicit opt-in command; there is no automatic or background synchronization.
- Detached branches and branches without an upstream are classified as needing attention before GWM attempts to fetch the configured remote.
- Dirty, ahead, diverged, detached, no-upstream, and ambiguous states are not updated.
- Fast-forward uses the exact fetched target SHA, rechecks state, and verifies the result.
- A repository failure does not stop others.
- Latest JSON is required; HTML, history, and logs are optional outputs. All configured output paths resolve beneath ProjectRoot.
- Exit codes: 0 when repository outcomes and outputs are successful; 1 when a repository needs attention or an optional output fails; 2 when a repository fails, required latest JSON fails, or startup/configuration fails. Code 2 takes precedence over code 1.

## Documentation map

- [Product roadmap](docs/ROADMAP.md) — milestone status and product direction.
- [M4 Execution Pack](docs/M4-EXECUTION-PACK.md) — canonical M4 scope, final verification evidence, limitations, and release decision.
- [Compatibility Matrix](docs/COMPATIBILITY.md) — tested runtime/dependency matrix and known gaps.
- [M2 Closeout](docs/M2-CLOSEOUT.md) and [M2 plan](docs/M2-PLAN.md) — historical M2 implementation detail.
- [M3 Execution Pack](docs/M3-EXECUTION-PACK.md) — historical M3 implementation evidence.
- [Specification](docs/SPECIFICATION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [GUI Architecture Decision](docs/GUI-ARCHITECTURE-DECISION.md) — optional WPF GUI boundary, scope, and verification requirements.
- [Post-v1 Development Checklist](docs/POST-V1-DEVELOPMENT-CHECKLIST.md) — approved GUI sequence and deferred follow-up work.
- [Synchronization policy](docs/SYNC-POLICY.md)
- [Configuration](docs/CONFIGURATION.md)
- [Test plan](docs/TEST-PLAN.md) — automated coverage and pending manual GUI verification.
- [Security](docs/SECURITY.md)
- [Changelog](CHANGELOG.md)

## Relationship to DevEnv Manager

GWM is an independent project with its own scope, implementation, tests, and release lifecycle. Future integration with DevEnv Manager may be evaluated if both projects mature and a clear benefit justifies the additional complexity. No shared runtime or code dependency is planned now.

## License

MIT. See LICENSE.
