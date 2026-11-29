# Post-v1.0 Development Checklist

> **Status:** Active — P1 discovery and GUI planning authorized  
> **Created:** 2026-11-29  
> **Current product baseline:** GWM v1.0.0  
> **Scheduling:** Not scheduled. This checklist does not authorize or commit implementation work.

This document records the approved post-v1.0 GUI direction and remaining candidate work. The user has authorized resuming GWM with P1 discovery and architecture first. Implementation must remain bounded and must not weaken the stable v1.0.0 safety baseline.

## Product guardrails

- [ ] Keep GWM independent from DevEnv Manager. Revisit integration only through a separate evidence-based scope decision.
- [ ] Preserve Windows PowerShell 5.1 compatibility unless an explicit decision changes the support policy.
- [ ] Keep Scan read-only and offline.
- [ ] Keep Sync explicit, fast-forward-only, and guarded by the existing safety checks.
- [ ] Never introduce automatic conflict resolution, reset, clean, stash, rebase, commit, push, or deletion of user work.
- [ ] Keep the CLI usable; a future GUI must reuse the same core behavior rather than duplicate Git logic.
- [ ] Prefer local verification and avoid unnecessary hosted CI runs or expanded matrices.

## Candidate workstreams

### P0 — PowerShell 7 compatibility (Deferred)

**Status:** Deferred by explicit planning decision on 2026-11-29. Windows PowerShell 5.1 remains the verified runtime baseline; do not expand the runtime matrix during the GUI MVP unless a concrete dependency requires it.

**Purpose:** Expand runtime compatibility without regressing the currently verified Windows PowerShell 5.1 experience.

- [ ] Review current PowerShell 5.1 implementation for runtime-specific behavior.
- [ ] Identify compatibility risks in encoding, filesystem/path handling, process invocation, native Git output, error handling, and module loading.
- [ ] Define the intended PowerShell 7 support range and Windows support boundary.
- [ ] Add or adapt tests that can run under both Windows PowerShell 5.1 and the selected PowerShell 7 version(s).
- [ ] Run the full existing regression suite under Windows PowerShell 5.1.
- [ ] Run the full regression suite under the selected PowerShell 7 version(s).
- [ ] Verify critical safety behavior is equivalent across runtimes (read-only Scan, explicit Sync, fast-forward-only updates, and preservation of unsafe/ambiguous repositories).
- [ ] Update the compatibility matrix with exact runtime, OS, Git, and Pester versions and evidence.
- [ ] Update CI only after local verification is stable; inspect workflow triggers and expected runner usage first.
- [ ] Update README, compatibility documentation, and release notes only when the support claim is backed by evidence.

**Exit criteria:** The same required safety and regression tests pass on Windows PowerShell 5.1 and the explicitly selected PowerShell 7 version(s); documentation accurately distinguishes supported from tested environments.

### P1 — GUI discovery and architecture

**Purpose:** Decide whether a desktop GUI solves a concrete workflow problem and establish a low-coupling design before implementation.

- [ ] Gather the actual workflows that are difficult or repetitive in the CLI today.
- [ ] Identify target users and the primary GUI use cases.
- [ ] Compare viable Windows desktop approaches against packaging, maintenance, accessibility, startup cost, PowerShell integration, and long-term support.
- [ ] Decide whether the GUI is an optional interface over the existing GWM core.
- [ ] Define a stable boundary between core operations and presentation; do not move or duplicate Git safety logic into UI event handlers.
- [ ] Define how the GUI invokes operations, receives structured results, handles cancellation, and displays errors.
- [ ] Define UI states for busy, completed, needs-attention, failed, and partially completed multi-repository operations.
- [ ] Define explicit confirmation requirements for Sync and any operation with side effects.
- [ ] Record the selected approach and rejected alternatives in the decision log.
- [ ] Reassess packaging and distribution impact before approving implementation.

**Exit criteria:** A documented problem statement, selected approach, architecture boundary, key UX flows, packaging implications, and explicit approval to proceed.

### P2 — GUI minimum viable workflow

**Purpose:** Deliver a small GUI that makes existing safe GWM operations easier without expanding the product's authority.

- [ ] Workspace overview showing configured root and repository count.
- [ ] Repository list showing branch, working-tree state, upstream/divergence, and operation outcome.
- [ ] Explicit Scan action with clear progress and completion summary.
- [ ] Per-repository details and actionable reasons why a repository needs attention.
- [ ] Explicit Sync action with a clear pre-operation confirmation.
- [ ] Sync results that distinguish updated, skipped/needs-attention, and failed repositories.
- [ ] Report viewing for existing JSON/HTML artifacts where practical.
- [ ] Settings access limited to supported, validated configuration.
- [ ] Accessible keyboard navigation, readable status indicators, and useful empty/error states.
- [ ] Tests for UI-to-core integration and confirmation/safety boundaries.
- [ ] Verify the CLI still works independently when the GUI is absent or fails.

**Exit criteria:** The GUI can perform the agreed Scan and explicitly confirmed Sync workflows through the shared core, while all existing CLI safety guarantees remain intact.

### P3 — Workflow and usability improvements

**Purpose:** Address demonstrated friction after observing real use; do not implement speculative convenience features.

- [ ] Review whether workspace switching is needed beyond the current single-root model.
- [ ] Evaluate repository grouping, tags, filtering, and search.
- [ ] Evaluate clearer Sync preview and per-repository confirmation details.
- [ ] Improve explanations for dirty, ahead, diverged, detached, no-upstream, and other blocked states.
- [ ] Evaluate notifications only if they solve a concrete user workflow problem.
- [ ] Check that any bulk action preserves explicit scope and confirmation.
- [ ] Record each accepted improvement with a reason and observable acceptance criteria.

**Exit criteria:** Each delivered improvement is tied to a demonstrated need and does not weaken predictability or safety.

### P4 — Reliability, maintenance, and release readiness

- [ ] Reassess performance with a representative workspace containing many repositories.
- [ ] Add scale tests only where measurements identify a meaningful risk or regression.
- [ ] Verify compatibility with supported Git versions and relevant Windows environments.
- [ ] Review configuration evolution and whether a migration mechanism is actually needed.
- [ ] Review logs/reports for privacy, redaction, and useful failure diagnostics.
- [ ] Verify GUI and CLI packaging from a clean extracted installation, if GUI is approved.
- [ ] Review installation, upgrade, and rollback instructions.
- [ ] Update test plan, compatibility matrix, architecture, specification, and user documentation as affected.
- [ ] Complete release notes, versioning, and a focused regression pass before a future release.

**Exit criteria:** The release candidate is reproducible, documented, tested on the declared support matrix, and retains all safety guarantees.

## Approved direction and confirmed decisions

The following decisions were confirmed by the user on 2026-11-29:

- GUI technology selection is delegated for evidence-based comparison and recommendation; no framework is selected yet.
- Distribution target: portable application first; assess an installer only if it provides a concrete benefit.
- Primary experience: a combined dashboard and repository explorer.
- Repository list fields: repository name, current branch, working-tree status, ahead/behind status, last commit, Sync eligibility, and attention reason.
- Operation history: lightweight history in the MVP; avoid a complex audit subsystem.
- Workspace selection: support switching between multiple workspaces if this fits the existing configuration model without disproportionate complexity; verify the current single-root contract before implementation.
- Settings: expose only basic, validated settings.
- Initial platform: Windows 10/11 and the currently verified Windows PowerShell 5.1 environment. Adjust to the user's actual environment and verify locally; do not claim untested support.
- MVP completion criteria: portable launch; workspace/repository display; read-only Scan; actionable repository state; explicit confirmed Sync; clear operation/error results; CLI regression-free; required regression suite passing; docs and packaging updated.
- Preserve the CLI as an independently usable interface over the shared core. GUI event handlers must not duplicate Git safety logic.

## Approved sequencing

1. **P1 — GUI discovery and architecture:** compare at most two viable Windows GUI approaches, inspect the existing core and process boundaries, choose the smallest maintainable design, and record the decision before implementation.
2. **P2 — GUI MVP:** implement only the agreed dashboard/repository explorer and safe Scan/Sync workflow.
3. **P4 — Reliability, maintenance, and release readiness:** verify the integrated GUI/CLI behavior, packaging, privacy, and supported environment.
4. **P3 — UX improvements:** include only improvements justified by actual use; keep this deliberately narrow.
5. **P0 — PowerShell 7 compatibility:** deferred; reconsider only when there is a concrete need and capacity.

P1 and the GUI direction are authorized. This does not authorize speculative features or changes to the safety model.

## Effort estimate and control

Planning estimate for the approved GUI scope, excluding P0:

| Workstream | Target focused effort |
|---|---:|
| P1 — Discovery and architecture | 2 hours |
| P2 — GUI MVP | 12–16 hours |
| P4 — Reliability and packaging | 4–5 hours |
| P3 — Essential UX improvements | 2–3 hours |
| **Target total** | **20–26 focused hours** |
| **Planning reserve / escalation threshold** | **42 focused hours** |

These are provisional estimates, not commitments or measured delivery rates. Re-estimate after P1 and the first working GUI prototype. Do not spend the reserve merely because it exists; if the work approaches 42 hours, reassess scope and technical approach before extending it. Track focused effort separately from elapsed calendar time.

## Decision log

| Date | Record |
|---|---|
| 2026-11-29 | Post-v1.0 candidate work captured as a deferred checklist. No implementation workstream has been scheduled or approved. Current focus remains DEM and Tymetry. |
| 2026-11-29 | User authorized resuming GWM with GUI discovery (P1) and approved the GUI product direction, MVP fields, lightweight history, portable-first distribution, basic settings, and Windows 10/11 / Windows PowerShell 5.1 initial environment. PowerShell 7 remains deferred. Planning target is 20–26 focused hours with a 42-hour reassessment threshold. |

## Explicitly out of scope unless separately approved

- Automatic conflict resolution or automatic repair of repository state.
- Automatic commit, push, rebase, merge, stash, reset, clean, or deletion.
- Background or scheduled synchronization.
- Remote credential or authentication management.
- Cloud workspace management or multi-user collaboration.
- Plugin architecture.
- GWM/DEM code or runtime coupling.

## Resume checklist

When GWM work resumes:

- [ ] Re-read this checklist and reconcile it with the current repository state.
- [ ] Review current DEM/Tymetry capacity and confirm GWM is ready to resume.
- [ ] Select one workstream and define its scope; do not start all workstreams together.
- [ ] Review the current AI Engineering Standard and GWM instructions/policies.
- [ ] Inspect Git state, branches, workflows, and compatibility evidence before editing.
- [ ] Create a focused branch and define acceptance criteria.
- [ ] Prefer local verification; use hosted CI only when the change is ready and the workflow is relevant.
- [ ] Update this checklist and related project documentation as decisions or work status change.

## Decision log

| Date | Record |
|---|---|
| 2026-11-29 | Post-v1.0 candidate work captured as a deferred checklist. No implementation workstream has been scheduled or approved. Current focus remains DEM and Tymetry. |
