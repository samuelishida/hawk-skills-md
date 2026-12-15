---
name: code-audit
description: Audit code with deterministic risk-pattern checks using available search and inspection capabilities, plus optional audit-* reviewers. Use when reviewing a diff, PR, or specific code. Supports report mode (default, stops for approval) and cleanup mode (auto-fix).
---

# Code Audit
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


The main path is deterministic: check the scoped diff against each
domain's risk patterns with available search and inspection tools. If
search is unavailable, inspect changed code manually and report that
limit. These checks own the findings. The `audit-*` reviewers are optional context gatherers —
they read the code and report raw observations back to the
orchestrator, which does the classification and the reply. None of
them knows the goal, the plan, or what the user is shipping.

That blindness is the point: a reviewer who knows the goal rationalizes
the code toward it; one who only has the diff and a narrow brief
evaluates the code on its own merits.

Briefs, anti-bias contracts, and output formats live in the agent
files (`audit-triage`, `audit-logic`, `audit-security`,
`audit-simplification`, `audit-research`, `audit-architecture`). This
skill orchestrates — it does not redefine them.

## Modes

- **Report** (default) — Produce a merged FIX/NOTE report and **stop**.
  No edits. Wait for human approval. Use when reviewing code you
  didn't write, reviewing a PR, or auditing a concern.
- **Cleanup** — Apply every FIX directly, then run the project's check
  command. Use as a post-implementation quality pass on your own code.

## Args

- `mode=report|cleanup` — default `report`.
- `tier=auto|light|standard|deep` — default `auto`. The `audit-triage`
  agent reads the diff and picks the tier; explicit values skip
  triage and use the static mapping below. Replaces the old
  `agents=full|light` knob (`agents=light` ≈ `tier=standard`,
  `agents=full` ≈ `tier=deep`).
- `scope=<files|diff|HEAD~N>` — default: the working diff against
  `HEAD`. Accepts an explicit file list, a `git diff` range, or `all`
  for the current working tree.

### Tier → domains

| Tier | Domains |
|------|-------------|
| `light` | logic, simplification |
| `standard` | logic, security, simplification, architecture |
| `deep` | logic, security, simplification, research, architecture |

Triage may pick any subset across these tiers. When `tier` is forced,
the static mapping above is used.

## Posture

Even in default mode this skill is licensed to improve the repo
**agnostic to scope, current quality, and conventions**. Conventions
are not a defense. If a function is a 200-line tangle, flag it even
if every neighboring function is also 200 lines. If an import pattern
is wrong in 20 files, it is still wrong — flag the diff and add a
NOTE for the broader cleanup. The goal is to leave the touched code
better than the average of its surroundings, not to match the average.

## Process

1. **Resolve scope**. From the args, build the file list and capture
   the diff. Group by layer (frontend, backend, shared). Note
   immediate imports/exports — neighbor files in scope for
   cross-cutting checks.

   Use available repository tools to get the changed file list and
   inspect focused diffs. Keep per-file context bounded; do not send a
   large concatenated diff when focused excerpts answer the question.

2. **Triage** (when `tier=auto`). If the runtime supports delegation,
   send the `audit-triage` brief with the changed file list, risk
   signals, and scope size. Otherwise, choose `standard` and inspect
   all four standard domains.

   When an independent reviewer returns a structured reply, parse it:

   ```
   tier: <light|standard|deep>
   specialists: <subset>
   reason: <…>
   ```

   The triage decision is **not surfaced to the user** — log it
   internally and proceed. (If the user explicitly asks "why these
   specialists?", show the `reason`.)

   **If the reply doesn't parse** (missing `tier:` line, unknown tier
   value, empty specialists list, or no response): fall back to
   `tier=standard` (logic, security, simplification, architecture)
   and continue. Never silently skip the audit because triage failed.

   When `tier` is forced, skip this step and use the static mapping.

3. **Load shared context** when it exists and applies:
   - Relevant `.agents/standards/` files.
   - Relevant `.agents/common-mistakes/` files.
   - The project check command, when needed. Look it up; do not assume.

4. **Deterministic review (main path).** Check every domain in the
   triage subset against its signal set (see *Deterministic review*
   below). Use available search first; if none is available, inspect
   changed code line by line. Promote each supported finding to FIX,
   NOTE, or QUESTION. This is the primary findings source.

5. **Context gathering (optional reviewers).** When delegation is
   available, send the matching `audit-*` role briefs as independent
   reviewers. If the delegation tool requires tmux and is unavailable,
   use the runtime's background or child-agent mechanism (for example
   `bg_run` with a `pi -p` child, `bg_delegate`, or `run_background`).
   Only if no separate-context mechanism exists, apply the relevant role
   briefs in the main agent and label the review as non-independent.

   Skip any role not in the triage subset.

   `code-audit` is this workflow, not a reviewer role. Do not delegate
   it as though it were a separate reviewer.

   Use the role brief below when the runtime does not load a separate
   reviewer profile. Keep briefs concise and include only context
   required for the review.

   A reviewer **does not classify findings**. It reports raw
   observations and risks. The main agent owns all
   FIX/NOTE/QUESTION classification and the final reply. If a reviewer
   returns empty or unparseable results, skip them and proceed.

6. **Merge the outputs**:
   - Combine the deterministic findings (step 4) with the gatherers'
     raw observations (step 5), doing the FIX/NOTE/QUESTION
     classification yourself.
   - Dedupe by `path:line` + similar issue text. When two sources
     flag the same line, keep the more concrete fix and append the
     other's reasoning as a supporting "Why".
   - Concatenate NOTEs. Drop exact duplicates only.
   - Surface every QUESTION immediately to the user — do not guess.

7. **Verify before claiming a FIX** (the orchestrator's last gate):
   - **Schema changes** — confirm against migrations / live schema.
   - **Import patterns** — grep current usage; if the codebase already
     does it the proposed way, drop the FIX.
   - **Defensive guards** — trace the call sites; if the condition is
     provably unreachable, prefer deleting dead code over adding a
     guard.
   - **Standards conflicts** — if a finding contradicts an
     observed dominant pattern, flag the *standard* for review and
     downgrade the FIX to a NOTE.

   Anything not verifiable becomes a NOTE, not a FIX.

8. **Act on the merged output**:
   - **Report mode**: emit the report (template below) and stop.
   - **Cleanup mode**: apply every FIX. Run the check command,
     capturing output:
     Capture or filter large output with capabilities available in the runtime. If the check fails, fix it before reporting back.

## Deterministic review (main path)

Check each domain's signal set below against the scoped changes with
available search and inspection capabilities. Promote every supported
match to a finding: fix unambiguous from the pattern
→ **FIX**; needs human judgment or verification against out-of-scope
code → **NOTE**; requires the user to decide → **QUESTION**. Feed
these through the normal merge, verify, and report pipeline.

### Deterministic signal checks

| Domain | Signals to check (each supported match → FIX unless noted) |
|--------|------------------------------------------------|
| **Logic** | bare `except:` (swallows errors), `while True` with no `break`, unguarded division `x / y` / `x // y` (0-able), `[0]` / `.next()` / `len() - 1` before an empty-check, `range(n + 1)` off-by-one risk, `except Exception: pass` |
| **Security** | `eval(` / `exec(` / `os.system(` / `shell=True`, SQL built by string interpolation (`f"SELECT … {` , `%` / `.format(` on a query), `==` compared against a secret/PIN (no `hmac.compare_digest`), `pickle.loads`, `yaml.load(` without `Loader=`, hardcoded `password` / `secret` / `token` / `api_key` literals |
| **Simplification** | nesting deeper than 4 levels (`for`/`if`/`try`), duplicated blocks, unused imports/vars, commented-out code |
| **Architecture** | `global ` mutation, module-level mutable singleton, circular-import pairs, one module mixing DB/API/UI layers |

## Specialist user-prompt template

The agent's system prompt already contains the role, anti-bias
contract, verification rule, and output schema. The orchestrator
sends only the per-call context:

```
## Files / diff in scope

{{focused per-file diff excerpts, or full file content when the file is outside the diff}}

## Relevant standards, when available

{{full content of every relevant `.agents/standards/` file}}

## Relevant common mistakes, when available

{{full content of every relevant `.agents/common-mistakes/` file}}

## Context

{{optional — e.g. "this diff covers Inc 5–7" for callers like
implement-plan-audited; omit for plain code-audit}}
```

That's the entire user prompt. No role re-statement, no anti-bias
restatement, no output-format restatement — those are in the agent.

## Output template (orchestrator → user)

```markdown
# Code Audit Report: {{scope}}

## FIX
1. [path:line] — issue
   Why: …
   Fix: …
   Verify: …
   Source: logic / security / simplification / research / architecture
   (multiple if specialists agreed)

## NOTE
1. [path:line] — observation

## QUESTION
1. … (surface immediately, do not guess)
```

In report mode, stop here. In cleanup mode, apply each FIX and run
the check command before reporting.

## Rules

- Deterministic pattern checks are the main path. Use available search
  or inspect files manually when search is unavailable. Independent
  reviewers gather context; they do not gate the review.
- Run reviewers in parallel when the runtime supports delegation and
  parallel calls. They report raw observations; they do not classify.
- Triage **never** reviews code; it only classifies scope and picks
  domains. Its output schema is non-negotiable. The decision is
  internal — don't surface it unless asked.
- Gatherer prompts are self-contained — no shared history, plan
  paths, or goal context (the agent's anti-bias contract already
  forbids it).
- Conventions are observations, not defenses.
- Verification is the orchestrator's job: a FIX becomes an edit only
  after the orchestrator confirms it. Unverifiable → NOTE, never FIX.
- Run the check command when authorized and available. If it is
  blocked, report the unverified result; do not retry unchanged or
  bypass the restriction.
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
