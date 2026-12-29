---
name: extract-copilot-session-logs
description: Manual-only JSON export of Copilot session logs for this checkout using Docker or podman; no host Python required. Use only when explicitly invoked as $extract-copilot-session-logs or selected from the skills UI.
---

# Extract Copilot Session Logs

Export this checkout's Copilot sessions through the container-based extractor, under Docker
or podman. One of them is required; host Python is not.

1. Resolve the current Git root with `git rev-parse --show-toplevel`. Verify that it contains
   `scripts/extract_copilot_session_log.py`. If not, stop and report that the current directory
   is not a checkout of this repo; do not search elsewhere.
2. From the verified checkout root, run the export. It uses Docker when its engine answers and
   podman otherwise:

```bash
bash scripts/export_session_logs.sh copilot $ARGUMENTS
```

3. If it reports that Docker or podman is required, stop and ask the user to install one, or
   start it (Docker Desktop, or `podman machine start`).

The container gets read-only access to `/tmp` (for path-backed temporary image attachments)
and `~/.copilot`, read-write access to the checkout,
and, in a linked worktree, read-only access to the main repository's Git directory so the
extractor can tell which sessions belong to this repository. It does not get the rest of
the user's home directory.

With no arguments, the extractor exports every session for this repository into the
checkout.

If the user supplied extra arguments, pass them in place of `$ARGUMENTS`. Supported options
include `--strict`, `--state-root DIR`, `--tool-result-bytes N` (default 4,096; negative for
unlimited), and a session ID. Use `--help` for the complete interface. The old SQLite `--db`,
`--no-raw`, and `--raw-tool-result-bytes` options are no longer supported.

The extractor produces JSON only, with images inline. Report the
`copilot_session_log_raw_<session-id>.json` files written and tell the user to upload only
those files to Qualified. Markdown exports and image-description steps are no longer used.

If no matching sessions are found, report that and do not broaden the search.
