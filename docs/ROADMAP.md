# Product Roadmap

## Product direction

Git Workspace Manager (GWM) is a Windows-first, local utility for inspecting and safely synchronizing multiple Git repositories. It remains independent from DevEnv Manager. Integration or consolidation is only a future option to reassess after both tools mature; it is not part of the current product scope.

The four planned milestones, M1–M4, are complete and merged to `main`. The first stable release, [v1.0.0](https://github.com/imandodo01/Git-Workspace-Manager/releases/tag/v1.0.0), was published on 2026-11-28. Tag `v1.0.0` points to commit `b080dfc90c9636b080757d3d007e95b06d47e1c5`.

## Milestones

| Milestone | Status | Outcome | Scope |
|---|---|---|---|
| M1 — Foundation | Complete; merged to `main` | Safe multi-repository inspection and synchronization | Configuration loading, discovery, Scan, explicit guarded Sync, JSON snapshots, safety tests |
| M2 — Reporting & Observability | Complete; merged through PR #8 | Consistent, inspectable Scan/Sync reports and operational history | Shared report contract, JSON/HTML latest artifacts, history, retention, structured local logs, redaction, output failure handling |
| M3 — Workflow & Usability | Complete; merged through PR #9 | Common repository workflows require less manual effort | Selective repository operations, safe initialization, explicit VS Code opening, help and CLI usability |
| M4 — Release & Hardening | Complete; merged through PR #10 | Verified Windows PowerShell 5.1 release candidate with portable package | Configuration/filesystem hardening, scale baseline, security review, regression coverage, package builder and clean-extract validation |

GWM **v1.0.0 is published**. The [GitHub Release](https://github.com/imandodo01/Git-Workspace-Manager/releases/tag/v1.0.0) includes the portable ZIP and SHA-256 sidecar. The `v1.0.0` tag targets `main` at `b080dfc90c9636b080757d3d007e95b06d47e1c5`. PowerShell 7 compatibility remains unverified and is not part of this release.

## M4 closeout

- PR: [#10 — M4: Release hardening](https://github.com/imandodo01/Git-Workspace-Manager/pull/10)
- Merge commit: `371c1f126bb0676b04a647d85fba4be054fb0708`
- Tested branch HEAD: `549b5001ebc02e1bb0c7be620bcc20e442afd06b`
- Windows PowerShell 5.1.26100.9818 / Pester 3.4.0: **100 passed, 0 failed**.
- Packaging regression tests: **4 passed, 0 failed**.
- `git diff --check main...HEAD`: clean.
- Portable package rebuilt and smoke-tested from an extracted copy: Help, Initialize, and Scan succeeded; HTML, JSON, and log artifacts were generated.
- PowerShell 7 remains unverified.

### Post-M4 CI follow-up (2026-11-28)

- Added a minimal Windows PowerShell 5.1 / Pester 3.4.0 pull-request validation workflow in [PR #11](https://github.com/imandodo01/Git-Workspace-Manager/pull/11).
- First GitHub-hosted run [#46160218506](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46160218506) completed successfully: **100 passed, 0 failed, 0 skipped**.
- PR #11 was merged to `main` on 2026-11-28 as squash commit `d522a31744fd9f16eafc8576db272d15b956b632`. The workflow now lives on `main`; it runs on matching pull requests targeting `main`.
- Both PR #11 runs passed 100 tests with 0 failures and 0 skips.
- The initial `actions/checkout@v4` Node.js 20 deprecation warning was addressed in [PR #12](https://github.com/imandodo01/Git-Workspace-Manager/pull/12), merged as `00a389cf1af089a5e9c2b1c783d865970dffdfdf` with `actions/checkout@v7` (Node.js 24 runtime).
- The post-upgrade hosted run [#46161521916](https://github.com/imandodo01/Git-Workspace-Manager/actions/runs/46161521916) completed successfully: **100 passed, 0 failed, 0 skipped**.

See the [M4 Execution Pack](M4-EXECUTION-PACK.md) for the complete M4 evidence, scale measurements, hardening details, and limitations. See [Compatibility Matrix](COMPATIBILITY.md) for the runtime support boundary and CI evidence.

## M2 implementation snapshot

The M2 output pipeline is integrated into `scripts/GWM.ps1` for both Scan and Sync:

- M2-A: shared versioned report envelope with stable summary counts and preserved repository-level outcomes.
- M2-B: self-contained HTML rendering from the same report object used for JSON.
- M2-C: latest JSON/HTML artifacts, immutable timestamped history, atomic latest writes, and constrained retention.
- M2-D: per-run UTF-8 NDJSON logs, allowlisted event fields, secret redaction, disabled-logging behavior, and retention.
- M2-E1: reporting/logging configuration defaults, normalization, and validation.
- M2-E2/E3: CLI integration, output failure isolation, and exit-code precedence covered by integration tests.

Historical M2 verification: Windows PowerShell 5.1 / Pester 3.4.0 reported 22 integration tests and 77 full-suite tests passed. Manual offline inspection of Scan and Sync HTML found no external dependencies. Empty-result HTML was covered by automated tests but not separately inspected in a browser. PowerShell 7 and CI were not verified in that M2 checkpoint. See [M2 Closeout](M2-CLOSEOUT.md).

## M3 verification snapshot

Historical M3 verification on Windows PowerShell 5.1.26100.9818 / Pester 3.4.0 reported 93 passed, 0 failed, 0 skipped. Manual checks covered Help, temporary-project initialization/no-overwrite, VS Code opening, and selective Scan. Selective Sync safety boundaries were covered by automated integration tests; no Sync was run against the live workspace.

See [M3 Execution Pack](M3-EXECUTION-PACK.md) for historical M3 evidence.

## Delivery and safety principles

- Keep `main` as the authoritative integration base.
- Use focused feature branches and pull requests for coherent changes.
- Define shared contracts before splitting work that consumes them.
- Parallelize only independent workstreams with isolated ownership and verification.
- Keep tests on disposable local Git repositories. Never use the configured real workspace as a destructive fixture.
- Run focused checks as soon as a workstream is testable, then run combined regression checks after integration.
- Preserve the explicit Sync opt-in and all M1 safety guarantees throughout future maintenance.

## Scope discipline

- Do not add selective Sync, a GUI, background scheduling, automatic conflict resolution, remote credential management, or DevEnv Manager integration without a separately reviewed scope decision.
- Never weaken the no-reset/no-clean/no-stash/no-rebase/no-force-push policy.
- Future changes must be justified by concrete user value or a demonstrated correctness, security, compatibility, or reliability gap.
