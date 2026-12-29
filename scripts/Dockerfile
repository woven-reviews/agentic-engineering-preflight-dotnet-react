# Runs the session-log extractors without requiring a host Python install.
#
# Built and run by extract-session-logs.sh / extract-session-logs.ps1 — see
# those for the bind-mount and cwd setup this image expects. Not meant to be
# run directly with plain `docker run`.
FROM docker.io/library/python:3.12-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*
# The extractor runs git on the bind-mounted checkout, which on Windows looks owned by
# another user; trust it so git doesn't refuse it as "dubious ownership".
RUN git config --system safe.directory '*'
RUN pip install --no-cache-dir \
    "session-log-extractors @ git+https://github.com/woven-reviews/session-log-extractors.git@v0.1.3"

WORKDIR /extractor
COPY extract_claude_session_log.py extract_codex_session_log.py extract_copilot_session_log.py ./

ENTRYPOINT ["python3"]
