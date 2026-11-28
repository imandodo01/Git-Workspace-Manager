# Git Workspace Manager (GWM)

A small, portable, Windows-first utility for safely inspecting and synchronizing multiple Git repositories from one configured workspace.

GWM reduces repetitive repository maintenance without hiding Git state or taking control away from the developer. It updates repositories that are safe to fast-forward and produces actionable reports for anything requiring human attention.

## Status

**M1 — Foundation is complete and merged to `main`.** The local-only Scan command and explicit Sync command are available. The user confirmed all 41 tests passed on Windows PowerShell 5.1 with Pester 3.4.0. The M1 merge commit is `d47379c7a8b51e8cdb6a76042eb3549864ecb620`.

**M2 — Reporting & Observability is complete and merged to `main` in commit `227e9d5c1aa5979258ed31ad5d962d90421bc369`.** The CLI now produces the shared versioned JSON report, optional self-contained HTML, timestamped history, and privacy-filtered NDJSON logs for Scan and Sync. The latest user-reported verification is 22/22 integration tests and 77/77 tests across the full Pester suite on Windows PowerShell 5.1 / Pester 3.4.0. Manual offline inspection of the generated Scan and Sync HTML reports is complete. Both rendered correctly without observed external dependencies; empty-result behavior was not explicitly verified. See the [M2 Closeout](docs/M2-CLOSEOUT.md), [Product Roadmap](docs/ROADMAP.md), [M2 Plan](docs/M2-PLAN.md), and [M2 Execution Pack](docs/M2-EXECUTION-PACK.md).

**M3 — Workflow & Usability is complete and merged to `main` via PR #9** (merge commit `b4d561871f476acc36e9471472558433bd211168`). Selective repository operations, safe initialization, explicit VS Code opening, and CLI help are available. The user-reported full verification was 93 passed, 0 failed, 0 skipped on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0. See [M3 Execution Pack](docs/M3-EXECUTION-PACK.md).

**M4 — Release & Hardening is in progress** on `feature/m4-release-hardening`. See the [M4 Execution Pack](docs/M4-EXECUTION-PACK.md) and [Compatibility Matrix](docs/COMPATIBILITY.md) for scope and evidence. PowerShell 7 and release readiness are not yet verified.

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
- PowerShell 5.1 minimum target; PowerShell 7 compatibility is desired.
- No database, background service, or mandatory external module.

## Quick start

1. Clone the repository's `main` branch.
2. Run `.\Start-GWM.cmd -Initialize` to create `config/settings.json` from the example template. This command never overwrites an existing settings file.
3. Set `workspace.root` to an existing workspace directory.
4. Leave `config/repositories.json` absent to use discovery mode; create it only when you want an explicit repository list.
5. Run a local-only scan:

   ```powershell
   .\Start-GWM.cmd
   ```

6. When ready to update eligible repositories, explicitly run:

   ```powershell
   .\Start-GWM.cmd -Mode Sync
   ```

7. Open one repository in VS Code only when explicitly requested:

   ```powershell
   .\Start-GWM.cmd -OpenRepository Tymetry
   ```

   This action opens one repository and does not run Scan or Sync. Use `.\Start-GWM.cmd -Help` to view usage without requiring configuration.

8. Optionally limit Scan or Sync to named repositories:

   ```powershell
   .\Start-GWM.cmd -Mode Scan -Repository Tymetry
   .\Start-GWM.cmd -Mode Scan -Repository Tymetry,Platforma
   .\Start-GWM.cmd -Mode Sync -Repository Tymetry
   ```

   Repository names are matched exactly (case-insensitively). Unknown, duplicate, or ambiguous names are rejected before any repository Git operation. Without `-Repository`, GWM processes all discovered repositories.

9. Run tests with `Invoke-Pester .\tests` (Pester 3.4-compatible syntax).

Maintainers can build a portable distribution ZIP and SHA-256 sidecar with:

```powershell
.\scripts\Build-GWM.Package.ps1
```

The output is written to the ignored `dist/` directory. The builder uses an explicit file allowlist, excludes tests and local runtime data, and refuses to overwrite an existing package unless `-Force` is supplied.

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

See:
- [Product roadmap](docs/ROADMAP.md)
- [M2 plan](docs/M2-PLAN.md)
- [M2 execution pack](docs/M2-EXECUTION-PACK.md)
- [Specification](docs/SPECIFICATION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Synchronization policy](docs/SYNC-POLICY.md)
- [Configuration](docs/CONFIGURATION.md)
- [Test plan](docs/TEST-PLAN.md)
- [Security](docs/SECURITY.md)

## Relationship to DevEnv Manager

GWM is an independent project with its own scope, implementation, tests, and release lifecycle. Future integration with DevEnv Manager may be evaluated if both projects mature and a clear benefit justifies the additional complexity. No shared runtime or code dependency is planned now.

## License

MIT. See LICENSE.
