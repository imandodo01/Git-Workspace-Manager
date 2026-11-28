# Security and Privacy

## 1. Local-first design

GWM runs locally and invokes the installed Git CLI. It does not require a server, cloud account, database, or external API.

## 2. Credentials

- Git authentication remains the responsibility of Git Credential Manager, SSH agent, or the user's existing Git setup.
- Never ask users to paste tokens or passwords into GWM configuration.
- Never log environment variables, credential helper output, private keys, or full remote URLs if they may contain credentials.
- Redact URL user-info and other known credential patterns before reporting remotes or serializing log diagnostics.
- Do not change credential helpers or authentication configuration.

## 3. Process invocation and repository boundaries

- Invoke Git with safely separated arguments rather than concatenating untrusted strings into a shell command.
- Treat repository paths, branch names, remote names, and Git output as untrusted data.
- Validate paths and enforce the configured workspace boundary for both registry entries and discovered repositories.
- Reject registered repository paths that traverse an existing reparse-point segment beneath the workspace; discovery does not descend into reparse-point directories.
- The configured workspace root itself is the explicit trust boundary.
- Do not execute commands or scripts discovered inside managed repositories.

## 4. HTML and JSON reports

- HTML-encode dynamic Git-, filesystem-, and configuration-derived values for their HTML context.
- Generated HTML includes embedded CSS and no external scripts, stylesheets, analytics, images, or JavaScript dependencies; it is designed to work offline.
- JSON serialization uses the shared versioned report envelope consumed by both JSON and HTML output.
- Avoid collecting repository file contents; reports contain paths and status metadata only.
- The CLI integration tests verify report generation and output failure handling. Scan and Sync HTML were also manually inspected offline; no external dependencies were observed.

## 5. Output path and filesystem safety

- Reporting and logging paths are configured as relative paths beneath ProjectRoot. Rooted paths and explicit `.` or `..` segments are rejected by configuration validation.
- The shared output-directory resolver canonicalizes paths and rejects existing reparse-point/symlink/junction segments along the resolved path.
- History/log retention is limited to matching GWM-owned filename patterns in the target directory's direct children. It does not recurse and preserves unrelated names, directories, and reparse-point entries.
- Retention revalidates the canonical parent and filename immediately before deletion; log retention also rechecks that the candidate is still a regular non-reparse-point file.
- Immutable history writes refuse filename collisions. Latest-artifact writes use a temporary sibling file and an atomic replace where supported, with a same-directory move/overwrite fallback for compatibility.
- Keep output roots within the project by default. Do not configure paths outside ProjectRoot.

## 6. Logs and data minimization

- Store local logs and reports under the GWM project directory by default.
- Ignore local configuration, reports, and logs in Git.
- The CLI writes one UTF-8 NDJSON log per run when logging is enabled. Entries use an allowlist of operational fields: timestamp, run ID, mode, event, repository display name, sanitized error, and known summary counts.
- Arbitrary event properties, process arguments, environment variables, and file contents are not serialized.
- URL user-info and sensitive query values are redacted using the Core helper; common secret assignments and Bearer values are additionally redacted.
- Disabled logging returns without resolving or creating the log directory.
- Logging retention defaults to 30 GWM-owned log files across Scan and Sync; zero disables pruning.
- Logging/history retention failures are surfaced as output warnings and do not change repository eligibility or hide repository-level failures.

## 7. Operational safety

GWM must not perform destructive Git operations or rewrite history. A failed or ambiguous repository state results in a report and manual intervention, not an attempted repair.

The M2 CLI integration preserves the M1 safety boundary: Scan remains offline/read-only; Sync remains explicit and fast-forward-only. Latest JSON is required. HTML, history, and logs are optional outputs; their failures are visible as warnings and reflected in the exit code without rewriting repository-level results. The full local Pester suite has passed at the current checkpoint; manual offline-browser inspection of Scan and Sync reports passed; empty-result behavior was not explicitly verified.
