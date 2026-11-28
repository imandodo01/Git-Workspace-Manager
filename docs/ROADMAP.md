# Product Roadmap

## Product direction

Git Workspace Manager (GWM) is a Windows-first, local utility for inspecting and safely synchronizing multiple Git repositories. It remains independent from DevEnv Manager. Integration or consolidation is only a future option to reassess after both tools mature; it is not part of this roadmap.

The delivery plan uses four product milestones. M1 is complete. M2 implementation, local verification, documentation review, and closeout commit `a5781a8` are complete on `feature/m2-reporting-observability`; PR #8 is awaiting integration into `main`.

## Milestones

| Milestone | Status | Outcome | Scope | Exit condition |
|---|---|---|---|---|
| M1 — Foundation | Complete; merged to `main` | Safe multi-repository inspection and synchronization | Configuration loading, discovery, Scan, explicit guarded Sync, JSON snapshots, safety tests | M1 acceptance and local PowerShell/Pester verification complete |
| M2 — Reporting & Observability | Implementation, local verification, manual offline HTML inspection, documentation review, and closeout commit complete; PR #8 awaiting merge | Consistent, inspectable Scan/Sync reports and operational history | Shared report contract, JSON/HTML latest artifacts, history, retention, structured local logs, redaction, output failure handling | Reviewed implementation is integrated into `main`; evidence and verification limits are documented |
| M3 — Workflow & Usability | Planned | Common repository workflows require less manual effort | Selective repository operations, clearer configuration/setup validation, optional VS Code actions, CLI usability | Workflow acceptance criteria pass without weakening M1 safety boundaries |
| M4 — Release & Hardening | Planned | GWM is ready for a tagged v1.0 release | PowerShell compatibility, scale/performance checks, CI, security review, documentation, release packaging | Release gate in the specification and test plan passes |

## M2 implementation snapshot

The M2 output pipeline is integrated into `scripts/GWM.ps1` for both Scan and Sync:
- M2-A: shared versioned report envelope with stable summary counts and preserved repository-level outcomes.
- M2-B: self-contained HTML rendering from the same report object used for JSON.
- M2-C: latest JSON/HTML artifacts, immutable timestamped history, atomic latest writes, and constrained retention.
- M2-D: per-run UTF-8 NDJSON logs, allowlisted event fields, secret redaction, disabled-logging behavior, and retention.
- M2-E1: reporting/logging configuration defaults, normalization, and validation.
- M2-E2/E3: CLI integration, output failure isolation, and exit-code precedence are implemented and covered by integration tests.

Latest user-reported verification on Windows PowerShell 5.1 / Pester 3.4.0:
- `Invoke-Pester .\tests\GWM.Integration.Tests.ps1`: 22 passed, 0 failed.
- `Invoke-Pester .\tests`: 77 passed, 0 failed, 0 skipped, 0 pending, 0 inconclusive.
- `git diff --check`: no whitespace errors; Git displayed LF-to-CRLF conversion warnings for `M2-CLOSEOUT.md`, `M2-PLAN.md`, and `ROADMAP.md`.

Scan and Sync HTML were manually inspected offline; no external dependencies were observed. The empty-result renderer has automated test coverage but was not separately inspected in a browser. PowerShell 7 and CI results are not claimed. See [M2 Closeout](M2-CLOSEOUT.md) for evidence.

## Delivery approach

- Keep one authoritative integration base: `main`.
- Use focused feature branches and pull requests for coherent work.
- Define shared contracts before splitting work that consumes them.
- Parallelize only independent workstreams with isolated ownership and verification.
- Keep tests on disposable local Git repositories. Never use the configured real workspace as a destructive fixture.
- Run focused checks as soon as a workstream is testable, then run combined regression checks after integration.
- Preserve the explicit Sync opt-in and all M1 safety guarantees throughout later milestones.

## M2 workstreams

1. **Report contract and renderer:** shared versioned run/report envelope and self-contained HTML renderer.
2. **History and retention:** preserve latest report paths while adding timestamped history and bounded retention.
3. **Operational logging:** local structured run logs, retention, and safe diagnostics.
4. **CLI integration and failure semantics:** connect the modules, preserve repository outcomes, and define output-failure exit-code precedence.
5. **Security, verification, and documentation:** validate HTML encoding, serialization, path handling, redaction, retention, failure behavior, and user guidance.

See [M2 Plan](M2-PLAN.md) and [M2 Execution Pack](M2-EXECUTION-PACK.md) for detailed scope, dependencies, evidence, and handoff.

## Scope discipline

- M2 does not add selective Sync, a GUI, background scheduling, automatic conflict resolution, remote credential management, or DevEnv Manager integration.
- M3 does not weaken the no-reset/no-clean/no-stash/no-rebase/no-force-push policy.
- M4 release readiness requires actual test and CI evidence; documentation or static review alone is insufficient.
- Milestone scope may be adjusted when implementation evidence reveals a correctness or safety issue. Record material scope changes in the decision log.
