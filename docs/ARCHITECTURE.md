# Architecture

## 1. Architectural direction

GWM's operational core remains a small, modular PowerShell command-line utility. Its modules are separated by responsibility and avoid unnecessary abstractions. The optional post-v1.0 WPF interface is a separate presentation layer over the existing CLI; it does not change the core's technology or runtime boundary.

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
              \       /
        Repository Results
                  |
       Shared Run Report Envelope
                  |
       +----------+-----------+----------------+
       |          |           |                |
   Latest JSON  Latest HTML  History       NDJSON Log
   (required)   (optional)   (optional)     (optional)
       |          |           |                |
       +----------+-----------+----------------+
                  |
          Terminal Summary
          + Exit Code
```

**Integration status:** the report, HTML, history, logging, and normalized configuration modules are integrated into `scripts/GWM.ps1` for both Scan and Sync. The same normalized report envelope is used for JSON and HTML. Required latest JSON failures and optional artifact warnings are handled by the documented exit-code contract.

### Entry point
- `Start-GWM.cmd`: double-click launcher.
- `scripts/GWM.ps1`: command-line entry point for help, safe initialization, explicit VS Code opening, and Scan / Sync routing. Scan is the default.

### Configuration
- Loads local settings and repository registry.
- Applies documented defaults.
- Validates workspace, Git, reporting, and logging settings before repository operations.
- Normalizes reporting/logging formats, paths, enablement, and retention settings for the CLI pipeline.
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
- `src/GWM.Reporting.psm1` provides `New-GwmHtmlReport`, a self-contained HTML renderer with embedded CSS and HTML-encoded dynamic values.
- `src/GWM.History.psm1` provides canonical output-directory resolution, timestamped immutable history artifacts, atomic latest-artifact writes, and constrained retention.
- `scripts/GWM.ps1` writes `latest-scan.json` / `latest-sync.json` as required outputs and writes matching HTML files when `html` is enabled.
- When history is enabled, JSON and configured HTML artifacts are stored under `<reporting.outputDirectory>/history`.
- Output helpers do not decide Git eligibility or alter repository state.

### Operational logging
- `src/GWM.Logging.psm1` provides per-run UTF-8 NDJSON logs, allowlisted event fields, redaction, and bounded retention.
- Logging is enabled by default; disabled logging returns without creating a log directory or file.
- Logging and retention failures are surfaced as output warnings and do not alter repository outcomes.

### VS Code integration
- Explicit `-OpenRepository <name>` uses the `code` CLI to open one validated repository in a new window.
- Opening a repository is independent from Scan and Sync; no automatic or mass-opening occurs.

## 3. Data flow and safety boundaries

Scan performs local inspection only and never fetches. Sync parses and validates configuration before any network operation, validates repository paths, and captures local state. Invalid repositories are failed; detached HEAD and branches without an upstream are classified as needing attention before fetch. Remaining repositories fetch the configured remote, recalculate divergence, and only update a clean attached branch with a valid upstream and behind-only relationship. The update uses fast-forward-only semantics and final state is verified and recorded.

Both modes pass their repository results to one shared report envelope. JSON and HTML are generated from that same normalized object. Latest JSON is required; HTML, timestamped history, and logs are optional outputs. Output failures are added to `OutputWarnings` and do not rewrite repository-level statuses. Required latest JSON failure results in exit code 2; optional output warnings result in exit code 1 unless exit code 2 already applies.

## 4. Failure isolation

Errors are isolated per repository wherever safe. Invalid global configuration stops the run before repository operations. A repository-specific failure is recorded and processing continues for other repositories. A failure to write required reports must be surfaced clearly and must not be reported as a successful complete run. Secondary artifact failures must remain distinct from repository-level FAILED results and preserve the original repository results.

## 5. Configuration and portability

- Tracked example configuration contains placeholders and portable examples only.
- User-specific configuration is local and ignored.
- Workspace root is configured, not hardcoded.
- Reporting/logging output paths are validated as relative paths under ProjectRoot; helpers reject rooted/traversal paths and existing reparse-point path segments.
- Runtime outputs remain inside the GWM directory by default.
- No machine identity or account identifier is required.

## 6. Optional GUI boundary (approved post-v1.0 direction)

The approved GUI is an optional WPF presentation layer hosted by Windows PowerShell 5.1. It is launched separately and invokes the existing CLI entry point in a child process for Scan and Sync. The CLI remains the sole owner of repository discovery, Git inspection, Sync eligibility, fast-forward execution, report generation, and exit-code semantics.

The GUI consumes the normalized JSON report and process output to display workspace and repository state. It must not issue Git commands independently, reproduce safety decisions, or become a prerequisite for CLI use. Sync requires explicit user confirmation in the GUI before the child process is started.

The first version uses the single workspace configured in the existing settings file. Multi-workspace profiles, a separate runtime, a web/Electron shell, and speculative plugin infrastructure are not part of the MVP. See [GUI Architecture Decision](GUI-ARCHITECTURE-DECISION.md).

## 7. Future extension points

Potential future additions include additional report formats, configurable remote policies, and DevEnv Manager integration. These are not current implementation requirements. Keep current module boundaries sufficient but do not build speculative extension infrastructure.
