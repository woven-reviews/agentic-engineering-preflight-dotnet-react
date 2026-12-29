# Environment Preflight

A tiny app on the **same stack** you'll use for the assessment — ASP.NET Core (.NET 10) + Postgres
backend, React + TypeScript + Vite frontend, all orchestrated with Docker Compose. It does nothing
interesting on purpose: its only job is to confirm your machine can **build and run the stack**
*before* your timer starts, so you don't lose any of your window to setup.

Run this ahead of time. If it comes up green, you're ready.

## Run it

```bash
docker compose --profile dev up --watch
```

First run pulls base images and restores/installs dependencies — that's the slow part, and
running it now means it's cached when the real app arrives. Subsequent runs are fast.

Then open:

- **Frontend:** <http://localhost:5173> — should show **✅ Stack is up** with `database: ok`.
- **API health:** <http://localhost:8080/health> → `{"status":"ok"}`

Seeing the green check on the frontend means the whole chain works: the frontend built and
served, reached the backend, and the backend reached Postgres.

Once the green check shows, the page also gives you your pre-flight key,
`WOVEN-PREFLIGHT-GREEN`, and a **Return to Woven to unlock your assessment** button, which opens
<https://scenarios.woventeams.com/preflight/passed?key=WOVEN-PREFLIGHT-GREEN>. If the link doesn't
unlock your assessment, paste the key into your Woven Getting Started page. The key and the
button only appear on a green check.

## If it doesn't come up

- **Docker not running** — start Docker Desktop (or `podman machine start`) and retry.
- **Compose `--watch` not recognized** — you need Docker Compose v2.22 or newer.
- **Port already in use** (5173, 8080) — stop whatever's using it, or set `API_HOST_PORT` /
  `FRONTEND_HOST_PORT` before running the command above.
- **Slow first build** — expected; let it finish once.

- **Windows: a script fails with `bad interpreter`, `$'\r': command not found`, or `no such file
  or directory`.** Your copy was cloned before we fixed line endings, and `git pull` doesn't
  rewrite files you already have. Delete the folder and clone again, or run this from the repo
  root (it discards any local changes):

  ```bash
  git rm -r --cached -q .
  git reset --hard
  ```

Tear down with `docker compose --profile dev down` (add `--volumes` if you also want to drop the
database volume).

## Using podman

No Docker? Podman works in its place, for this preflight and for the assessment, including its
session-log exports. Set it up once:

```bash
brew install podman podman-compose            # Linux: your package manager's podman and podman-compose
podman machine init --cpus 4 --memory 8192    # macOS/Windows; the 2 GB default is too small
podman machine start
```

Run `podman machine start` again after every reboot. Then run the preflight with
`podman-compose`, which has no `--watch` (nothing here needs it):

```bash
podman-compose --profile dev up --build
```

Open the same two URLs; the green check means the same thing. Tear down with
`podman-compose --profile dev down` (add `--volumes` to drop the database volume).

## Session log extraction

Manual exports run in a container under Docker or podman; no host Python installation is
needed. The manual extractor image installs the pinned `session-log-extractors` v0.1.3
release. Docker or podman must be running, and the first image build needs network access to
install the library.

For a manual export, invoke the Claude command or Codex/Copilot skill from this checkout's
root. They run `scripts/export_session_logs.sh`, which builds `scripts/Dockerfile`, mounts only
the relevant harness session data read-only, and writes exports into the checkout. The
extractors produce JSON only, with images inline; upload only the JSON files to Qualified.
Markdown exports and image-description steps are no longer used.

Manual exports are scoped to sessions belonging to the current repository. Use `--strict`
to restrict selection to sessions started in the checkout root. `--help` lists the
supported options, including `--output`, explicit session selection, and
`--tool-result-bytes`. The wrappers retain the repository's 4,096-byte result cap even
though the library default is larger.
