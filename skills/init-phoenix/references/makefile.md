# Makefile

Bundled reference for `init-phoenix` (Phase 6). Copy verbatim into the target repository.

## Contents

- [Reference: Makefile](#reference-makefile)

---

## Reference: Makefile

```makefile
# <app_name>/Makefile
.PHONY: up down setup console logs restart test format credo dialyzer check

# Start all services
up:
	docker compose up -d

# Stop all services
down:
	docker compose down

# Setup database, deps, and assets (first-time or reset)
setup:
	docker compose exec -e ERL_FLAGS="" app mix deps.get
	docker compose exec -e ERL_FLAGS="" app mix ecto.setup
	docker compose exec -e ERL_FLAGS="" app mix assets.setup

# Remote IEx console attached to running app node
console:
	docker compose exec -e ERL_FLAGS="" app \
		iex --sname console --cookie <app_name>_dev_cookie --remsh <app_name>@<app_name>

# Tail logs
logs:
	docker compose logs -f

# Restart the app container only
restart:
	docker compose restart app

# Run tests
test:
	docker compose exec -e ERL_FLAGS="" app mix test

# Format code
format:
	docker compose exec -e ERL_FLAGS="" app mix format

# Run Credo
credo:
	docker compose exec -e ERL_FLAGS="" app mix credo --strict

# Run Dialyzer
dialyzer:
	docker compose exec -e ERL_FLAGS="" app mix dialyzer

# Full check: format + compile + credo + test + dialyzer
check:
	docker compose exec -e ERL_FLAGS="" app mix format --check-formatted
	docker compose exec -e ERL_FLAGS="" app mix compile --warnings-as-errors
	docker compose exec -e ERL_FLAGS="" app mix credo --strict
	docker compose exec -e ERL_FLAGS="" app mix test
	docker compose exec -e ERL_FLAGS="" app mix dialyzer
```
