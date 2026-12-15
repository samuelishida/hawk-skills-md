---
name: init-phoenix
description: Initialize a full Phoenix project from an AI-scaffold repo. Generates Docker environment, Makefile, standards, and config with all BEAM/macOS/Docker gotchas pre-solved. Invoked directly, not routed from coding-process. Use when starting a Phoenix project from a bare AI-scaffold repo and the Docker environment, Makefile, and standards files need to be bootstrapped.
disable-model-invocation: true
---

# Initialize a Phoenix Project

Bootstrap a Docker-based Phoenix dev environment from a bare AI-scaffold repo (`.agents/`, `.claude/`, `.cursor/`, `.plans/`, `AGENTS.md`, `CLAUDE.md`).

**Phase 1 — Requirements:** ask user for project name, description, Elixir/OTP/Alpine/Node/Phoenix versions, mix phx.new flags, infra services, extra deps, host ports. Record all values.

**Phase 2 — `.tool-versions` + generate Phoenix:** write `.tool-versions`; generate Phoenix in `/tmp` (NEVER in target dir); rsync into repo root preserving existing scaffold; clean up `/tmp`.

**Phase 3 — Extra deps:** edit `mix.exs` deps (dialyxir, credo, typed_ecto_schema ALWAYS included, plus user-requested); run `mix deps.get` and `mix compile`.

**Phase 4 — Docker environment:** verify Docker base image tag exists before writing Dockerfile; write `Dockerfile.dev`, `docker-compose.yml`, `.dockerignore`.

**Phase 5 — Configure dev:** `config/dev.exs` binds to `{0,0,0,0}`, DB host from env, live reload `fs_poll` (Docker-on-macOS), libcluster Gossip if included; `lib/<app>/application.ex` cluster topology; `config/runtime.exs` verify `PHX_HOST`/`DATABASE_URL` from env.

**Phase 6 — Makefile:** single entry point for all dev ops. Gotchas: `ERL_FLAGS=""` for setup/console, `--sname console --remsh`, static hostname in compose.

**Phase 7 — Credo config:** write `.credo.exs`.

**Phase 8 — Standards files:** write `.agents/standards/backend/{elixir,phoenix,testing}.md` + `index.yml`.

**Phase 9 — Update AGENTS.md + CLAUDE.md:** stack versions, Docker commands via make, architecture paths, conventions, verification steps.

**Phase 10 — Verify and init git:** `make up`, `make setup`, curl healthcheck, BEAM console ping, `make check`, `git init && git add -A && git commit`.

**Rules:** verify Docker base image tag exists first; static hostname on app container; `-e ERL_FLAGS=""` for docker compose exec; `-sname` for dev clustering; `fs_poll` for live reload on macOS; named volumes for deps/_build; NEVER run `mix phx.new` in target dir; never hardcode unverified versions; Makefile is single entry point; update index.yml for standards.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
