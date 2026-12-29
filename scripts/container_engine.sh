# Picks the container engine for session capture (capture_hook.sh) and the manual session-log
# exports. Source it, then call woven_engine:
#
#   . scripts/container_engine.sh && woven_engine || echo "no engine ($WOVEN_ENGINE_PROBLEM)"
#
# Docker comes first whenever its engine answers; podman is used otherwise. What matters is
# the engine reached, not the CLI's name: the docker CLI pointed at podman's socket through
# DOCKER_HOST counts as podman. On success it sets:
#
#   WOVEN_CLI      the command to run: docker or podman
#   WOVEN_ENGINE   the engine behind it: docker or podman
#   WOVEN_RUN_OPTS run flags for podman on Linux: --userns=keep-id when rootless, so the
#                  candidate's -u uid:gid stays their own uid on the host and can write the
#                  checkout, and --security-opt label=disable, so SELinux hosts (Fedora, RHEL)
#                  let the container use its bind mounts without relabelling the user's files.
#                  podman machine on macOS maps bind mounts to the caller's uid, so keep-id is
#                  not needed there (verified)
#
# When the docker CLI drives podman it also exports DOCKER_BUILDKIT=0: BuildKit there builds in
# a buildx container and never loads the image into podman's store; the classic builder does.
#
# It returns 1 when neither engine answers, with WOVEN_ENGINE_PROBLEM set to missing (neither
# CLI installed), denied (this user may not reach one) or down (not running). POSIX sh.

woven_engine() {
  WOVEN_CLI= WOVEN_ENGINE= WOVEN_RUN_OPTS= WOVEN_ENGINE_PROBLEM=missing
  if command -v docker >/dev/null 2>&1; then
    if _woven_out=$(docker version --format '{{.Server.Version}} {{range .Server.Components}}{{.Name}} {{end}}' 2>&1); then
      WOVEN_CLI=docker WOVEN_ENGINE=docker
      case "$_woven_out" in *Podman*) WOVEN_ENGINE=podman && export DOCKER_BUILDKIT=0 ;; esac
    else
      _woven_problem "$_woven_out"
    fi
  fi
  # On Linux a podman engine is driven by the podman CLI when there is one: only it takes
  # --userns=keep-id (the docker CLI rejects that mode).
  if [ -z "$WOVEN_CLI" ] || { [ "$WOVEN_ENGINE" = podman ] && [ "$(uname -s)" = Linux ]; }; then
    if command -v podman >/dev/null 2>&1; then
      if _woven_out=$(podman info --format '{{.Host.Security.Rootless}}' 2>&1); then
        WOVEN_CLI=podman WOVEN_ENGINE=podman
        # The answer is the last line: rootless podman with no systemd user session (WSL2,
        # ssh without lingering) prints a WARN line on stderr before it.
        if [ "$(uname -s)" = Linux ] && [ "${_woven_out##*
}" = true ]; then
          WOVEN_RUN_OPTS=--userns=keep-id
        fi
      elif [ -z "$WOVEN_CLI" ]; then
        _woven_problem "$_woven_out"
      fi
    fi
  fi
  if [ "$WOVEN_ENGINE" = podman ] && [ "$(uname -s)" = Linux ]; then
    WOVEN_RUN_OPTS="$WOVEN_RUN_OPTS --security-opt label=disable"
  fi
  [ -n "$WOVEN_CLI" ]
}

# The most useful reason so far: permission denied beats not running beats not installed.
_woven_problem() {
  case "$1" in
    *"ermission denied"* | *"ccess is denied"*) WOVEN_ENGINE_PROBLEM=denied ;;
    *) [ "$WOVEN_ENGINE_PROBLEM" = denied ] || WOVEN_ENGINE_PROBLEM=down ;;
  esac
}
