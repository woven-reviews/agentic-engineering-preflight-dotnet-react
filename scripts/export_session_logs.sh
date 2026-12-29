#!/usr/bin/env bash
# Manual JSON export of this checkout's sessions, run by the extract-*-session-logs command and
# skills. The extractor runs in a container under Docker or podman (container_engine.sh), so
# the host needs no Python.
#
#   bash scripts/export_session_logs.sh <claude|codex|copilot> [extractor options]
#
# The container gets read-write access to the checkout, read-only access to the harness's own
# session store and, in a linked worktree, to the main repository's Git directory (so the
# extractor can tell which sessions belong to this repository). Codex and Copilot also get /tmp,
# read-only, for path-backed temporary image attachments. Nothing else of the home directory.
#
# The two "nothing to do" messages below exit 0: Claude Code aborts a slash command whose `!`
# line exits non-zero, and the model would never see them.
harness=$1
case "$harness" in
  claude | codex | copilot) shift ;;
  *) echo "usage: bash scripts/export_session_logs.sh <claude|codex|copilot> [options]" >&2 && exit 2 ;;
esac

r=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
if [ ! -f "$r/scripts/extract_${harness}_session_log.py" ]; then
  echo "no scripts/extract_${harness}_session_log.py under $r — not inside a checkout of this repo (or a candidate clone of it); nothing to extract"
  exit 0
fi
. "$r/scripts/container_engine.sh"
if ! woven_engine; then
  echo "Docker or podman is required to run the extractor — install one, or start it (Docker Desktop, or \`podman machine start\`), and try again"
  exit 0
fi

image="rfp-monster-session-log-extractor:local"
"$WOVEN_CLI" build -q -t "$image" "$r/scripts" >/dev/null || exit 1

# Mount sources are real paths: under podman machine on macOS a path through a symlink such
# as /tmp (-> /private/tmp) names the VM's own directory, not the Mac's. /tmp comes first so
# anything mounted inside it stays visible.
mounts=()
[ "$harness" = claude ] || mounts+=(-v "$(cd /tmp && pwd -P):/tmp:ro")
mounts+=(-v "$r:$r")
common=$(git -C "$r" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)
case "$common/" in / | "$r"/*) ;; *) mounts+=(-v "$common:$common:ro") ;; esac
case "$harness" in
  claude) store="$HOME/.claude/projects" ;;
  codex) store="$HOME/.codex/sessions" ;;
  copilot) store="$HOME/.copilot" ;;
esac
[ -d "$store" ] && mounts+=(-v "$(cd "$store" && pwd -P):$store:ro")

# $WOVEN_RUN_OPTS is deliberately unquoted: it is empty or flags with no spaces in them.
exec "$WOVEN_CLI" run --rm -e HOME="$HOME" -u "$(id -u):$(id -g)" $WOVEN_RUN_OPTS -w "$r" \
  "${mounts[@]}" "$image" "/extractor/extract_${harness}_session_log.py" "$@"
