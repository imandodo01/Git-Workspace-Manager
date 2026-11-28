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
- Validate paths and enforce the configured workspace boundary.
- Do not execute commands or scripts discovered inside managed repositories.

## 4. HTML and JSON reports

- HTML-encode dynamic Git-, filesystem-, and configuration-derived values for their HTML context.
- The standalone renderer uses embedded CSS and no external resources or JavaScript.
- Ensure JSON serialization is standards-compliant.
- Avoid collecting repository file contents; report paths and status metadata only.
- The renderer is a helper module; CLI generation and offline browser behavior still require M2 integration/manual verification.

## 5. Output path and filesystem safety

- Reporting and logging paths are configured as relative paths beneath ProjectRoot. Rooted paths and explicit `.` or `..` segments are rejected by configuration validation.
- The shared output-directory resolver canonicalizes paths and rejects existing reparse-point/symlink/junction segments along the resolved path.
- History/log retention is limited to matching GWM-owned filename patterns in the target directory's direct children. It does not recurse and preserves unrelated names, directories, and reparse-point entries.
- Retention revalidates the canonical parent and filename immediately before deletion; log retention also rechecks that the candidate is still a regular non-reparse-point file.
- Immutable history writes refuse filename collisions. Latest-artifact writes use a temporary sibling file and an atomic replace where supported, with a same-directory move/overwrite fallback for compatibility.
- Keep output roots within the project by default. Do not configure paths outside ProjectRoot.

## 6. Logs and data minimization

- Store local logs and reports under the GWM directory by default.
- Ignore local configuration, reports, and logs in Git.
- The logging helper writes UTF-8 NDJSON and serializes only an allowlist of operational fields: timestamp, run ID, mode, event, repository display name, sanitized error, and known summary counts.
- Arbitrary event properties, process arguments, environment variables, and file contents are not serialized.
- URL user-info and sensitive query values are redacted using the Core helper; common secret assignments and Bearer values are additionally redacted.
- Disabled logging returns without resolving or creating the log directory.
- Retention count zero disables pruning. Logging/history retention failures are returned as warnings/results to the caller.
- CLI integration must surface output failures without changing repository eligibility or hiding repository-level failures.

## 7. Operational safety

GWM must not perform destructive Git operations or rewrite history. A failed or ambiguous state results in a report and manual intervention, not an attempted repair.

The M2 artifact safeguards reduce unintended filesystem effects, but they do not replace end-to-end integration tests. M2-E2/E3 must verify output failure isolation and exit-code behavior before the output pipeline is considered accepted.
