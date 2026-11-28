# Architecture

## 1. Architectural direction

GWM is a small, modular PowerShell command-line utility. Its modules are separated by responsibility, but the initial implementation should avoid frameworks, plugin systems, databases, or unnecessary abstractions.

## 2. High-level components

```text
Launcher (CMD) / PowerShell entry point
                  |
            Configuration
                  |
       Repository Discovery/Registry
                  |
              Mode Router
              /       \
           Scan         Sync
            |            |
      Git Inspection  Fetch + Inspection
            |            |
       Repository Results + Shared Run Report Envelope
                            |
              +-------------+------------------+
              |             |                  |
          JSON output   HTML renderer       Run history
          (legacy CLI)  (standalone module) (standalone module)
                                               |
                                        Retention helpers

                         Operational logging
                         (standalone module)
```

**Integration boundary:** the report, HTML, history, logging, and normalized configuration helpers exist on the M2 feature branch. They are not yet connected as a complete output pipeline in `scripts/GWM.ps1`. The current entry point still serializes the shared report envelope to the legacy latest JSON path directly. Do not infer CLI availability from module availability.

### Entry point
- `Start-GWM.cmd`: double-click launcher.
- `scripts/GWM.ps1`: command-line entry point and explicit Scan / Sync mode routing. Scan is the default.

### Configuration
- Loads local settings and repository registry.
- Applies documented defaults.
- Validates schema, workspace, and reporting/logging settings before repository operations.
- Normalizes reporting and logging settings for future M2 CLI integration.
- Does not store credentials.

### Repository discovery and registry
- Resolves one configured workspace root.
- Finds Git working trees according to discovery settings.
- Allows explicit include/exclude behavior.
- Normalizes paths and avoids duplicate processing.
- Does not recursively enumerate inside a discovered repository.

### Git inspection
- Invokes Git CLI with argument-safe process invocation.
- Captures exit codes and standard output/error separately.
- Queries branch, upstream, status, and divergence.
- Does not parse human-formatted output when Git offers stable porcelain or machine-readable output.

### Synchronization policy and executor
- Makes a decision from an explicit repository state model.
- Fetches the selected remote.
- Re-inspects state after fetch.
- Executes only a fast-forward-only update when all preconditions pass.
- Never runs destructive or history-rewriting commands.

### Shared report model
- `New-GwmRunReport` constructs a versioned Scan/Sync envelope.
- The envelope carries run metadata, summary counts, repository results, and output warnings.
- Unknown divergence values remain unavailable/null rather than being coerced to zero.
- The model preserves original repository-level status values and separates output warnings from repository outcomes.

### Reporting modules
- `src/GWM.Reporting.psm1` provides `New-GwmHtmlReport`, a standalone self-contained HTML renderer with embedded CSS and HTML-encoded dynamic values.
- `src/GWM.History.psm1` provides canonical output-directory resolution, timestamped immutable history artifacts, atomic latest-artifact writes, and constrained retention.
- These modules accept normalized report data or serialized content; they do not decide Git eligibility or alter repository state.
- The current CLI has not yet wired these modules into Scan/Sync execution.

### Operational logging
- `src/GWM.Logging.psm1` provides per-run UTF-8 NDJSON logging, allowlisted event fields, redaction, and bounded retention.
- Disabled logging returns without creating a log directory or file.
- Logging and retention failures are returned as structured results/warnings for a future CLI caller; current CLI integration remains pending.

### VS Code integration
- Optional integration through the `code` CLI is a future M3 capability.
- Opening a repository is an explicit user action or a deliberate configured behavior.
- No automatic mass-opening.

## 3. Data flow and safety boundaries

Scan performs local inspection only and never fetches. Sync parses and validates configuration before any network operation, validates repository paths, and captures local state. Invalid repositories are failed; detached HEAD and branches without an upstream are classified as needing attention before fetch. Remaining repositories fetch the configured remote, recalculate divergence, and only update a clean attached branch with a valid upstream and behind-only relationship. The update uses fast-forward-only semantics and final state is verified and recorded.

The M2 output design consumes the resulting repository data through one shared report envelope. JSON and HTML should be rendered from that same object. History and logging are secondary artifact concerns and must not change repository eligibility or rewrite repository outcomes. CLI integration must define how required latest JSON failures and secondary HTML/history/log failures affect process exit status.

## 4. Failure isolation

Errors are isolated per repository wherever safe. Invalid global configuration stops the run before repository operations. A repository-specific failure is recorded and processing continues for other repositories. A failure to write required reports must be surfaced clearly and must not be reported as a successful complete run. Secondary artifact failures must remain distinct from repository-level FAILED results and preserve the original repository results.

## 5. Configuration and portability

- Tracked example configuration contains placeholders and portable examples only.
- User-specific configuration is local and ignored.
- Workspace root is configured, not hardcoded.
- Reporting/logging output paths are validated as relative paths under ProjectRoot; helpers reject rooted/traversal paths and existing reparse-point path segments.
- Runtime outputs remain inside the GWM directory by default.
- No machine identity or account identifier is required.

## 6. Future extension points

Potential future additions include additional report formats, configurable remote policies, and DevEnv Manager integration. These are not implementation requirements for the initial release. Keep current module boundaries sufficient but do not build speculative extension infrastructure.
