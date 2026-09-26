# Docker environment

Bundled reference for `init-phoenix` (Phase 4). Copy these files verbatim into the target repository; the flags and mounts encode the BEAM/macOS gotchas.

## Contents

- [Reference: Dockerfile.dev](#reference-dockerfiledev)
- [Reference: docker-compose.yml](#reference-docker-composeyml)
- [Reference: .dockerignore](#reference-dockerignore)

---

## Reference: Dockerfile.dev

```dockerfile
# <app_name>/Dockerfile.dev
ARG ELIXIR_VERSION=<elixir_version>
ARG ERLANG_VERSION=<erlang_version>
ARG ALPINE_VERSION=<alpine_version>

FROM hexpm/elixir:${ELIXIR_VERSION}-erlang-${ERLANG_VERSION}-alpine-${ALPINE_VERSION}

# Install system dependencies
RUN apk add --no-cache \
    build-base \
    git \
    inotify-tools \
    postgresql-client \
    curl

# Set working directory
WORKDIR /app

# Install hex + rebar
RUN mix local.hex --force && \
    mix local.rebar --force

# Cache dependencies
COPY mix.exs mix.lock ./
RUN mix deps.get && mix deps.compile

# Copy application code
COPY . .

# Default command
CMD ["mix", "phx.server"]
```

## Reference: docker-compose.yml

```yaml
# <app_name>/docker-compose.yml
services:
  app:
    build:
      context: .
      dockerfile: Dockerfile.dev
    hostname: <app_name>
    ports:
      - "${PHX_PORT:-<phoenix_port>}:4000"
    volumes:
      - .:/app
      - deps:/app/deps
      - build:/app/_build
    environment:
      - MIX_ENV=dev
      - DB_HOST=db
      - PHX_HOST=localhost
      - ERL_FLAGS=-cookie <app_name>_dev_cookie -sname <app_name>
    depends_on:
      db:
        condition: service_healthy
    stdin_open: true
    tty: true
    networks:
      - <app_name>_net

  db:
    image: postgres:<postgres_version>-alpine
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    ports:
      - "${DB_PORT:-<db_port>}:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 5s
      retries: 5
    networks:
      - <app_name>_net

  # --- Add additional services below as needed ---
  # Example: OpenSearch
  # opensearch:
  #   image: opensearchproject/opensearch:<opensearch_version>
  #   environment:
  #     - discovery.type=single-node
  #     - DISABLE_SECURITY_PLUGIN=true
  #     - OPENSEARCH_INITIAL_ADMIN_PASSWORD=<generated_password>
  #   ports:
  #     - "${OPENSEARCH_PORT:-9200}:9200"
  #   volumes:
  #     - opensearch_data:/usr/share/opensearch/data
  #   healthcheck:
  #     test: ["CMD-SHELL", "curl -s http://localhost:9200/_cluster/health | grep -q '\"status\":\"green\\|yellow\"'"]
  #     interval: 10s
  #     timeout: 5s
  #     retries: 10
  #   networks:
  #     - <app_name>_net

volumes:
  deps:
  build:
  pgdata:
  # opensearch_data:

networks:
  <app_name>_net:
    driver: bridge
```

## Reference: .dockerignore

```
_build/
deps/
.git/
.elixir_ls/
.agents/
.claude/
.cursor/
.plans/
*.md
.tool-versions
```
