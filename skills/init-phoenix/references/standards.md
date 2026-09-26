# Standards files

Bundled reference for `init-phoenix` (Phase 8). Elixir, Phoenix/Ecto and Testing standards plus the standards index; write each section into `.agents/standards/`.

## Contents

- [Reference: Elixir Standards](#reference-elixir-standards)
- [Documentation](#documentation)
- [Typespecs](#typespecs)
- [Naming](#naming)
- [Module Organization](#module-organization)
- [Pipe Operator](#pipe-operator)
- [Pattern Matching](#pattern-matching)
- [Error Handling](#error-handling)
- [Control Flow](#control-flow)
- [Collections](#collections)
- [Anti-Patterns to Avoid](#anti-patterns-to-avoid)
- [Comments](#comments)
- [Reference: Phoenix Standards](#reference-phoenix-standards)
- [Context Boundaries](#context-boundaries)
- [Controllers](#controllers)
- [Schemas & Changesets](#schemas--changesets)
- [LiveView](#liveview)
- [Ecto Queries](#ecto-queries)
- [Routes](#routes)
- [Templates](#templates)
- [Reference: Testing Standards](#reference-testing-standards)
- [Organization](#organization)
- [Naming](#naming)
- [Assertions](#assertions)
- [Phoenix Testing](#phoenix-testing)
- [Doctests](#doctests)
- [Reference: Standards Index](#reference-standards-index)

---

## Reference: Elixir Standards

```markdown
# Elixir Language Standards

Sources: Official Elixir docs (naming conventions, library guidelines, anti-patterns, typespecs, writing documentation), Christopher Adams' elixir_style_guide, Credo checks.

---

## Documentation

- **Every module** MUST have `@moduledoc`. Use `@moduledoc false` only for internal implementation modules.
- **Every public function** MUST have `@doc` with a description and `## Examples` section using `iex>` prompts (verified by doctests).
- **Every custom type** MUST have `@typedoc`.
- First paragraph of `@moduledoc`/`@doc` must be a concise one-line summary — tools extract it.
- Reference modules in backticks: `` `MyApp.Hello` ``. Reference functions with arity: `` `world/1` ``. Use `c:` for callbacks, `t:` for types.
- Use second-level headers (`##`) in docs; first-level is reserved for module/function names.
- Document multi-clause functions before the first clause only.
- NEVER use `@doc` on private functions.

## Typespecs

- **Every public function** MUST have `@spec`.
- **Every private function** MUST have `@spec` (project rule — stricter than community norm).
- Place `@spec` directly before the function definition, after `@doc`, with no separating blank line.
- Name the main type for a module `t`: `@type t :: %__MODULE__{...}`.
- Use named arguments for clarity: `@spec days_since_epoch(year :: integer, month :: integer, day :: integer) :: integer`.
- NEVER use `string()` — use `String.t()`, `binary()`, or `charlist()`.
- Reserve `no_return()` only for functions that truly never return.
- Use `@impl true` on all callback implementations.

## Naming

- `snake_case` for: variables, functions, module attributes, atoms, file names.
- `CamelCase` for: modules. Keep acronyms uppercase: `SomeXML`, `ExUnit.CaptureIO`.
- Trailing `?` for boolean-returning functions: `valid?/1`.
- `is_` prefix ONLY for guard-compatible boolean checks: `is_admin/1`. Never for non-guard checks.
- Trailing `!` for functions that raise on failure; always pair with a tuple-returning variant.
- `size` = O(1), `length` = O(n).
- `get` returns nil/default on miss; `fetch` returns `{:ok, val}` or `:error`; `fetch!` raises.
- Private functions must NOT share names with public functions — use more descriptive names.
- No repeated fragments in module names: `Todo.Item` not `Todo.TodoItem`.

## Module Organization

Strict ordering within modules:

1. `@moduledoc`
2. `@behaviour`
3. `use`
4. `import`
5. `require`
6. `alias` (alphabetically sorted)
7. Module attributes (`@attr`)
8. `defstruct`
9. `@type` / `@typep` / `@opaque`
10. `@callback` / `@macrocallback` / `@optional_callbacks`
11. Public functions (`def`)
12. Private functions (`defp`)

Blank line between each group. One module per file unless a module is only used internally.

## Pipe Operator

- **NEVER** use a single pipe. One function call = normal syntax: `String.downcase(val)`.
- **ALWAYS** start pipe chains with a raw value (variable, string, struct), never a function call.
- Use parentheses for ALL functions in pipe chains, including zero-arity.
- One pipe per line in multiline chains.
- Never pipe into anonymous functions or blocks.

## Pattern Matching

- Use `map.key` (dot syntax) for required keys that must exist. Use `map[:key]` only for optional keys.
- When operands are expected to be booleans, use `and/or/not` instead of `&&/||/!`.
- Extract only pattern/guard-related variables in function heads. Use body-level matching for the rest.
- Prefer pattern matching in function heads over `case` when possible.
- Use `with` for happy-path chaining; avoid complex `else` blocks.

## Error Handling

- Return `{:ok, result}` or `{:error, reason}` tuples for expected failures.
- Provide bang (`!`) variants that raise alongside tuple-returning versions.
- Use `case` + pattern matching for error tuples — NEVER `try/rescue` for control flow.
- Exception module names must end with `Error`.
- Lowercase error messages, no trailing punctuation: `raise ArgumentError, "invalid input"`.

## Control Flow

- Never use `unless` with `else` — rewrite with positive case first.
- Always use parentheses for zero-arity function calls: `do_stuff()` not `do_stuff`.
- Prefer `cond` over nested `if/else`.

## Collections

- Use dot access (`map.key`) for required keys; bracket access (`map[:key]`) for optional keys.
- Prefer `[item | list]` over `list ++ [item]`.
- Structs must stay under 32 fields.
- Never create atoms from untrusted input; use `String.to_existing_atom/1`.

## Anti-Patterns to Avoid

1. **Exceptions for control flow** — use ok/error tuples.
2. **Boolean obsession** — use atoms/enums instead of multiple boolean flags.
3. **Primitive obsession** — model domain concepts with structs, not bare strings/integers.
4. **Alternative return types** — don't use options to change return types; create separate functions.
5. **Unsupervised processes** — all long-running processes must be in supervision trees.
6. **Unnecessary macros** — use functions instead when possible.
7. **Application config for libraries** — accept config via function parameters.
8. **Long parameter lists** — group related args in maps/structs/keyword lists.

## Comments

- Write self-explanatory code first; comments are a last resort.
- Use `TODO:`, `FIXME:`, `OPTIMIZE:`, `HACK:`, `REVIEW:` annotations with capitalized descriptions.
- One space between `#` and comment text.
```

## Reference: Phoenix Standards

```markdown
# Phoenix & Ecto Standards

Sources: Phoenix contexts guide, Phoenix controllers guide, Ecto.Changeset docs, Nimble HQ conventions.

---

## Context Boundaries

- Contexts encapsulate a domain area's data access and validation.
- Context names reflect business domains, not technical concerns (e.g., `Accounts`, `Billing`).
- Controllers and LiveViews ONLY call context functions — never access `Repo` or `Ecto` directly.
- When multiple contexts coordinate, use a dedicated service module.
- Organize internals with subdirectories: `queries/`, `schemas/`, `helpers/`.

## Controllers

- Standard CRUD actions only: `index`, `show`, `new`, `create`, `edit`, `update`, `delete`.
- All actions take exactly two parameters: `conn` and `params`.
- Pattern match params in function signatures.
- Use `~p` sigil paths with `:to` for internal redirects; `:external` for external URLs.
- Controller and view must share the same root name.

## Schemas & Changesets

- **ALWAYS** use `typed_ecto_schema` instead of `Ecto.Schema` — use `typed_schema` and `typed_embedded_schema` macros. This provides compile-time type derivation from schema definitions, eliminating manual `@type t` boilerplate and keeping types in sync with fields.
- Use `cast/4` for external data (forms, APIs) — performs type conversion with explicit field permissions.
- Use `change/2` for internal application data — assumes already valid.
- Pipeline pattern: `struct |> cast(params, fields) |> validate_required(required) |> validate_* |> unique_constraint(...)`.
- Create multiple changeset functions per schema for different operations: `changeset/2`, `create_changeset/2`, `registration_changeset/2`.
- Validations (no DB) run before constraints (require DB).

## LiveView

- `_live` suffix on LiveView modules.
- `_component` suffix on LiveComponent modules.
- LiveComponents go in `components/` subdirectory.
- HEEx templates alongside their live modules.
- Strings for event names in `handle_event/3`; atoms for internal messages in `handle_info/2`.
- Extract logic into context modules when LiveViews grow large.

## Ecto Queries

- Prefer pipe-based syntax over keyword-based.

## Routes

- Separate `scope` per `pipe_through`.

## Templates

- Standard HTML templates in `snake_case`.
- Partial files prefixed with underscore: `_card.html.heex`.
```

## Reference: Testing Standards

```markdown
# Testing Standards

Sources: ExUnit docs, Phoenix testing guide, community conventions.

---

## Organization

- Tests in `test/` mirroring `lib/` structure.
- Files named `*_test.exs` (`.exs`, not `.ex`).
- Use `async: true` whenever possible. When async is impossible, add a comment explaining why.

## Naming

- `describe` blocks use function name with arity: `describe "list/1" do`.
- Order `describe` blocks matching the source module's function order.
- Test names start with preconditions: `"with valid params, returns the user"`, `"given no input, raises an error"`.

## Assertions

- Expression under test on the LEFT, expected value on the RIGHT: `assert actual == expected`.
- Use `==` for exact value checks; pattern matching only for partial matches.
- Use `assert value == nil` rather than `refute value`.

## Phoenix Testing

- Controller tests for isolated logic; request tests for full plug pipeline.
- Controller describe blocks use action name with arity.
- Request test describe blocks use HTTP method + route: `describe "GET /keywords" do`.

## Doctests

- All public functions with `@doc` should include `## Examples` with `iex>` prompts.
- ExUnit's `doctest MyModule` verifies examples stay correct.
```

## Reference: Standards Index

```yaml
# Standards Index
# Read this first to find which standards apply to your task.
# Each entry maps to a file in .agents/standards/[area]/[name].md

backend:
  elixir:
    file: backend/elixir.md
    description: Elixir language conventions — naming, docs, specs, pipes, pattern matching, error handling, module layout
  phoenix:
    file: backend/phoenix.md
    description: Phoenix/Ecto conventions — contexts, controllers, schemas, changesets, LiveView, routes
  testing:
    file: backend/testing.md
    description: ExUnit testing conventions — organization, naming, assertions, doctests, async
```



