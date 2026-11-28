# Post-v1.0 Development Checklist

> **Status:** Deferred — planning record only  
> **Created:** 2026-11-29  
> **Current product baseline:** GWM v1.0.0  
> **Scheduling:** Not scheduled. This checklist does not authorize or commit implementation work.

This document preserves candidate work for a future GWM development cycle. The current focus remains DevEnv Manager (DEM) and Tymetry; GWM can remain on its stable v1.0.0 baseline until capacity is available.

## Product guardrails

- [ ] Keep GWM independent from DevEnv Manager. Revisit integration only through a separate evidence-based scope decision.
- [ ] Preserve Windows PowerShell 5.1 compatibility unless an explicit decision changes the support policy.
- [ ] Keep Scan read-only and offline.
- [ ] Keep Sync explicit, fast-forward-only, and guarded by the existing safety checks.
- [ ] Never introduce automatic conflict resolution, reset, clean, stash, rebase, commit, push, or deletion of user work.
- [ ] Keep the CLI usable; a future GUI must reuse the same core behavior rather than duplicate Git logic.
- [ ] Prefer local verification and avoid unnecessary hosted CI runs or expanded matrices.

## Candidate workstreams

### P0 — PowerShell 7 compatibility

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

## Suggested sequencing

1. Start with **P0 PowerShell 7 compatibility** because it is a bounded runtime-validation effort and can improve confidence in the existing core.
2. Run **P1 GUI discovery and architecture** as a separate decision activity; do not assume a GUI framework or start implementation before the design gate.
3. Proceed to **P2 GUI MVP** only after P1 is approved.
4. Pull items from **P3** only when actual usage justifies them.
5. Apply **P4** proportionately to each implementation/release batch rather than treating every item as a mandatory standalone project.

This is a suggested dependency order, not a scheduled commitment.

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
