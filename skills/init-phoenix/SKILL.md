---
name: init-phoenix
description: Initialize a full Phoenix project from an AI-scaffold repo. Generates Docker environment, Makefile, standards, and config with all BEAM/macOS/Docker gotchas pre-solved. Invoked directly, not routed from coding-process. Use when starting a Phoenix project from a bare AI-scaffold repo and the Docker environment, Makefile, and standards files need to be bootstrapped.
disable-model-invocation: true
---

# Initialize a Phoenix Project
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


Bootstrap a fully working Docker-based Phoenix dev environment from a bare AI-scaffold repo (one containing `.agents/`, `.claude/`, `.cursor/`, `.plans/`, `AGENTS.md`, `CLAUDE.md`). This skill captures every gotcha discovered during manual bootstrapping so they never need to be rediscovered.

## Process

### Phase 1: Gather Requirements

1. **Ask the user** for the following (provide sensible defaults where noted):

   | Parameter | Example | Default |
   |-----------|---------|---------|
   | Project name (snake_case) | `hermes` | — (required) |
   | One-line description | "Parallel dialer platform" | — (required) |
   | Elixir version | `1.19.5` | Latest stable |
   | Erlang/OTP version | `28.4.1` | Latest stable compatible with Elixir |
   | Alpine Linux version | `3.23.3` | Latest stable |
   | Node.js version (for esbuild/tailwind) | `24.14.1` | Latest LTS |
   | Phoenix version | `1.8.5` | Latest stable |
   | `mix phx.new` flags | `--live --binary-id` | `--live --binary-id` |
   | Infrastructure services | Postgres 18, OpenSearch 3.5.x | Postgres (latest stable) |
   | Extra mix deps | libcluster, oban, dialyxir, credo | dialyxir, credo |
   | Host port for Phoenix | `4000` | `4000` |
   | Host ports for other services | Postgres: `5432` | Standard defaults |

2. **Record all values** — they parameterize every template in subsequent phases.

### Phase 2: Set `.tool-versions` and Generate Phoenix

1. Write `.tool-versions`:
   ```
   erlang <erlang_version>
   elixir <elixir_version>-otp-<otp_major>
   nodejs <node_version>
   ```

2. Generate Phoenix project in `/tmp` (NEVER in the target directory):
   ```bash
   mix archive.install hex phx_new <phoenix_version> --force
   mix phx.new /tmp/<app_name> --app <app_name> <phx_new_flags> --no-install --no-agents-md
   ```

3. Copy generated files into repo root, preserving existing scaffold files:
   ```bash
   rsync -av --exclude='.git' \
     --exclude='AGENTS.md' --exclude='CLAUDE.md' \
     --exclude='.agents/' --exclude='.claude/' \
     --exclude='.cursor/' --exclude='.plans/' \
     /tmp/<app_name>/ ./
   ```

4. Clean up: `rm -rf /tmp/<app_name>`

### Phase 3: Add Extra Dependencies

1. Edit `mix.exs` — add to the `deps` function:
   - `{:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false}`
   - `{:credo, "~> 1.7", only: [:dev, :test], runtime: false}`
   - `{:typed_ecto_schema, "~> 0.4"}` (ALWAYS included — all schemas use `typed_schema`)
   - Any user-requested deps (libcluster, oban, etc.)

2. Run `mix deps.get` and inspect errors with output controls available in the runtime.

3. Run `mix compile` and inspect warnings with output controls available in the runtime.

### Phase 4: Create Docker Environment

1. **Verify the Docker base image tag exists** before writing any file:
   ```bash
   docker pull hexpm/elixir:<elixir_version>-erlang-<erlang_version>-alpine-<alpine_version>
   ```
   If the pull fails, try adjacent Alpine patch versions (e.g., `3.21.2`, `3.21.0`) until one succeeds. Use the working tag for all subsequent steps.

2. Write `Dockerfile.dev` — see [Reference: Dockerfile.dev](#reference-dockerfiledev).

3. Write `docker-compose.yml` — see [Reference: docker-compose.yml](#reference-docker-composeyml).

4. Write `.dockerignore` — see [Reference: .dockerignore](#reference-dockerignore).

### Phase 5: Configure Dev Environment

1. **`config/dev.exs`** — apply these changes:
   - Endpoint binds to `{0, 0, 0, 0}` (all interfaces, required for Docker)
   - DB hostname from `System.get_env("DB_HOST") || "localhost"`
   - Live reload backend: `backend: :fs_poll, backend_opts: [interval: 500]` (required for Docker-on-macOS — native fs events don't cross the VM boundary)
   - If libcluster: add Gossip topology config

2. **`lib/<app_name>/application.ex`** — if libcluster is included:
   - Replace the `DNSCluster` child spec with:
     ```elixir
     topologies = Application.get_env(:<app_name>, :cluster_topologies, [])
     {Cluster.Supervisor, [topologies, [name: <AppModule>.ClusterSupervisor]]}
     ```

3. **`config/runtime.exs`** — verify `PHX_HOST` and `DATABASE_URL` are read from env for prod.

### Phase 6: Create Makefile

Write `Makefile` — see [Reference: Makefile](#reference-makefile).

Key gotchas baked into the Makefile:
- `setup` and `console` use `-e ERL_FLAGS=""` to clear inherited flags from the container env — without this, `mix ecto.setup` and `iex --remsh` fail because they try to reuse the app's `--sname` flag and get a name conflict.
- `console` uses `--sname console --remsh <app_name>@<app_name>` — the hostname matches the static `hostname:` in docker-compose.yml, which is required because BEAM node names include the hostname.
- All dev operations go through `make` — this is the single entry point.

### Phase 7: Create Credo Config

Write `.credo.exs` — see [Reference: .credo.exs](#reference-credoexs).

### Phase 8: Create Standards Files

1. Write `.agents/standards/backend/elixir.md` — see [Reference: Elixir Standards](#reference-elixir-standards).
2. Write `.agents/standards/backend/phoenix.md` — see [Reference: Phoenix Standards](#reference-phoenix-standards).
3. Write `.agents/standards/backend/testing.md` — see [Reference: Testing Standards](#reference-testing-standards).
4. Write `.agents/standards/index.yml` — see [Reference: Standards Index](#reference-standards-index).

### Phase 9: Update AGENTS.md

Rewrite `AGENTS.md` with project-specific content:
- Stack section with exact versions
- Docker-based commands (all via `make`)
- Architecture paths (`/lib/<app_name>/`, `/lib/<app_name>_web/`, etc.)
- Conventions (conventional commits, one concern per PR, tests required)
- Verification steps (format, test, compile with warnings-as-errors)

Also update `CLAUDE.md` to match the same content.

### Phase 10: Verify and Init Git

Use output capture, filtering, or paging available in the runtime for large verification results. Keep excerpts focused.

Run these verification steps in order:

1. `make up` — all containers start, healthchecks pass
2. `make setup` — DB created, migrations run, assets built
3. `curl -s -o /dev/null -w "%{http_code}" http://localhost:<phoenix_port>` — expect `200` (output is tiny, inline)
4. Verify BEAM console connectivity:
   ```bash
   docker compose exec -e ERL_FLAGS="" app \
     erl -noshell -sname probe -setcookie <app_name>_dev_cookie \
     -eval "case net_adm:ping('<app_name>@<app_name>') of pong -> io:format(\"connected~n\"), halt(0); pang -> io:format(\"failed~n\"), halt(1) end"
   ```
5. `make check` (format/compile/credo/test/dialyzer). Use runtime output controls if needed.
6. `git init && git add -A && git commit -m "feat: initialize <app_name> Phoenix project"`

If a step fails, inspect the relevant error output and fix it before proceeding.

---

## Rules

- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
- **ALWAYS** verify the Docker base image tag exists before writing the Dockerfile — Alpine patch versions are unpredictable and change without notice
- **ALWAYS** set a static `hostname` on the app container in docker-compose.yml — BEAM node names depend on it and container IDs are dynamic
- **ALWAYS** use `-e ERL_FLAGS=""` for `docker compose exec` commands that run mix tasks or iex — the container's `ERL_FLAGS` (which set `--sname` for the running app) conflict with new BEAM instances spawned by exec
- **ALWAYS** use `-sname` (not `-name`) for dev clustering — simpler, no FQDN needed in local dev
- **ALWAYS** use `fs_poll` backend for live reload in Docker on macOS — native filesystem events do not cross the VM boundary
- **ALWAYS** use named volumes for `deps/` and `_build/` — bind-mounting these from macOS kills performance due to the osxfs/virtiofs overhead
- **NEVER** run `mix phx.new` in the target directory — generate in `/tmp` and rsync, preserving existing scaffold files (`.agents/`, `.claude/`, `.cursor/`, `.plans/`)
- **NEVER** hardcode versions in Dockerfile or compose without verifying they exist first
- The Makefile is the single entry point for all dev operations — every command should have a `make` target
- Standards files go in `.agents/standards/backend/` — always update `index.yml` to index them

---


## Bundled references

The file templates this skill writes are long, exact, and meant to be copied verbatim. They live in
`references/`, one level deep, and are read only when that phase runs:

| Phase | Reference | Contains |
|---|---|---|
| 4 | [`references/docker.md`](references/docker.md) | `Dockerfile.dev`, `docker-compose.yml`, `.dockerignore` |
| 6 | [`references/makefile.md`](references/makefile.md) | the project `Makefile` |
| 7 | [`references/credo.md`](references/credo.md) | `.credo.exs` |
| 8 | [`references/standards.md`](references/standards.md) | Elixir, Phoenix/Ecto and Testing standards, plus the standards index |

Read the reference for the phase you are executing, then copy it into the target repository. Do not
paraphrase the file contents — the gotchas they encode are the reason this skill exists.
