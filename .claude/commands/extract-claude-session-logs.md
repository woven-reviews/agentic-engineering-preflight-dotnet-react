---
description: Export Claude Code session logs for this project as JSON
allowed-tools: Bash(git -c "alias.woven-export=!bash scripts/export_session_logs.sh" woven-export claude:*), Read
---

Export this checkout's Claude sessions as JSON using the container-based extractor, under
Docker or podman. One of them is required; host Python is not. If neither is available, stop
and tell the user to install or start Docker or podman.

!`git -c "alias.woven-export=!bash scripts/export_session_logs.sh" woven-export claude $ARGUMENTS`

**Scoping.** Run from anywhere inside this repo's checkout or a candidate clone of it: git
runs the export from the checkout root (a `!` git alias always does), so an earlier `cd`
does not matter. The extractor selects sessions belonging to this repository; it does not
fall back to unrelated sessions elsewhere. If no matching sessions are found, report that
and do not broaden the search.

The container gets read-only access to `~/.claude/projects`, read-write access to this
checkout, and, in a linked worktree, read-only access to the main repository's Git directory so
the extractor can tell which sessions belong to this repository. It does not need your whole
home directory.

With no arguments, the extractor exports every session for this repository into the checkout.

The extractor writes JSON files with images inline. Tell the user which
`claude_session_log_raw_<session-id>.json` files were written and to upload only those files to
Qualified. Markdown exports and image-description steps are no longer used.

Pass-through arguments include `--output DIR`, a session ID, `--strict`, and
`--tool-result-bytes N` (default 4,096; negative for unlimited). Use `--help` for all options.
