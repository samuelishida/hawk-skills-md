---
name: plan-large
description: Plan a large feature spanning multiple PRs or requiring architectural decisions. Writes a technical, increment-by-increment plan under `.plans/`, checks code before asking questions, validates plan structure, and reviews it before presenting. Use when the user describes multi-day work, cross-system changes, or sequencing dependencies.
---

# Plan a Large Feature
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


A large plan is a DAG of increments, each of which is the size of a
`plan-small` plan. The output of this skill is a `.plans/<slug>/`
directory whose `plan.md` is technical enough that an implementer in a
fresh session can execute any increment without re-deriving design
decisions.

Quality gates (same shape as `plan-small`, scaled up):

1. **Question gate** — search code first, then ask only what code can't
   answer. Surface core architectural assumptions/decisions alongside
   questions.
2. **File output** — `.plans/<slug>/plan.md` is mandatory. Sibling files
   are optional and produced when their content exists.
3. **Self-improving review** — deterministic structural checks over
   the plan (main path) own the findings; the `plan-reviewer`
   subagent gathers extra context. Findings are applied before
   presenting.

The legacy "consider running /review-plan" suggestion is gone — the
deterministic review pass is mandatory and built in.

## Process

### Step 1 — Gather the design

Ask the user (or extract from the description) for:

- The problem this solves and for whom.
- High-level approach they're leaning toward.
- Known constraints (tech stack, timeline, team, deploy story).
- Open questions they already know about.

For initial codebase investigation, delegate up to three independent
questions when the runtime supports agents and parallel work helps:
existing patterns, related components, and verification patterns.
Otherwise, investigate them in the main agent. Keep each brief narrow
and return findings rather than raw output.

### Step 2 — Load context

- Standards from `.agents/standards/` (read `index.yml`, then
  relevant files).
- Common-mistakes from `.agents/common-mistakes/`.
- Learnings from `.agents/learnings/` (read `index.yml`, then the
  files whose `Reuse` mentions this plan's files/domains).
- Project check command.

### Step 3 — Question gate (search code, then ask)

Identical mechanism to `plan-small` Step 3:

1. Generate the questions that will shape architecture, increment
   order, and integration points.
2. **Search the code first** for each. If the answer is in the code,
   record it as `Answered from code: … — see <file:line>` and don't
   ask.
3. Use the runtime's question mechanism once, when available, to surface:
   - The remaining questions.
   - The **core architectural assumptions and decisions** the skill
     is planning to take. Examples relevant at this scale:
     - "I'm planning to keep the new feature behind a feature flag —
       confirm or override."
     - "I'm assuming the migration runs online (no downtime) using
       the existing `pgmigrate` setup — confirm or override."
     - "I'm planning to add a new `billing/` module rather than
       extend `payments/` — confirm or override."

### Step 4 — Adversarial pre-write pass (in your head)

Before writing the plan, stress-test the design:

- Top 5 risks or failure modes.
- At least one alternative architecture and the strongest argument
  for it.
- Gaps: migrations, backwards compat, observability, rollback,
  data backfill, feature flags, deprecations.
- What to prototype first to de-risk the rest.

You do not commit alternatives to the plan file (the plan should
contain only the chosen approach). You **do** record the chosen
approach's rationale and the risks it accepts.

### Step 5 — Decompose into ordered increments

Each increment must:

- Be a single PR that passes CI independently.
- Move the feature measurably forward.
- Have explicit dependencies (which prior increments it needs) and
  what it unblocks.
- Have done criteria observable from outside the code.
- Be estimated S / M / L.
- For non-trivial increments: include concrete file specs (signatures,
  data shapes, integration points, error paths) — see the file-spec
  shape in `plan-small/SKILL.md`.

### Step 6 — Write the plan to file

Slug rule: kebab-case from the user's request, ≤4 words. If
`.plans/<slug>/` exists, append `-2`, `-3`, etc.

```
.plans/<slug>/
├── plan.md          # mandatory
├── shape.md         # optional — shaping decisions, alternatives considered
├── standards.md     # optional — which standards apply, with pointers
├── references.md    # optional — similar code in repo to learn from
└── visuals/         # optional — mockups, diagrams, screenshots
```

`plan.md` structure:

```markdown
# {{Title}}

## Context
The problem, the constraints, the intended outcome.

## Architectural decisions
- Decision: <decision>. Rationale: …. Alternatives rejected: …
- … (the chosen approach's load-bearing decisions, briefly justified)

## Assumptions and answers from code
- Decision: <decision>. Source: code @ <file:line> | user-confirmed | default.
- … (output of Step 3's code search and user-answer round)

## Risks accepted
- <risk>: <mitigation or "accept; revisit if X">

## Increment DAG
A short list of increments and their dependency edges. Example:

- Inc 1 — Foundation (S) — depends on: none — unblocks: 2, 3
- Inc 2 — Schema (M) — depends on: 1 — unblocks: 4, 5
- Inc 3 — API (M) — depends on: 1 — unblocks: 5
- ...

## Increments

### Inc 1 — <title> (S|M|L)
**Depends on:** …
**Unblocks:** …
**Done criteria:** observable, one-line.

#### Files to touch
For each file (mandatory for non-trivial increments):

##### path/to/file.ext
- What changes: <one line>
- Function(s): <signatures>
- Data shapes: <input/output types or pseudo-schema>
- Integration points: <callers / callees>
- Error paths: <failures and handling>

#### Edge cases
- …

#### Verification
- Run: <check command>
- Tests to add/update: …
- Done: …

### Inc 2 — …
…

## Cross-cutting verification
Any end-to-end checks that span multiple increments (e.g. "after Inc 5,
manually walk through the user flow at /widgets and confirm…").

## Standards / common-mistakes referenced
- <path> — applies to: …

## Open questions (CONSIDER from review)
- … (filled by the review pass; empty initially)

## Out of scope
- Explicit non-goals. Future work that isn't this plan.
```

### Step 7 — Deterministic review (main path)

Check the structural requirements below with available search and
inspection capabilities. If search is unavailable, inspect the plan
manually. Promote each issue to MUST-FIX, SHOULD-FIX, or CONSIDER.

### Step 8 — Optional independent review

Use the `plan-reviewer` brief through the runtime's delegation
interface when available. If the delegation tool requires tmux and is
unavailable, use the runtime's background or child-agent mechanism
(for example `bg_run` with a `pi -p` child, `bg_delegate`, or
`run_background`). Otherwise, review the plan in the main agent and
state that the review was not independent.

Reviewer context includes the plan, relevant standards and common
mistakes when those files exist.

Reviewer prompt:

```
## Plan content

{{paste full plan.md content here}}

## Standards (pasted inline)

{{full content of relevant .agents/standards/ files}}

## Common mistakes (pasted inline)

{{full content of relevant .agents/common-mistakes/ files}}

## Posture: multi-increment plan

This plan is structured as a DAG of increments spanning multiple
PRs. In addition to the eight standard review dimensions, also
review:

9.  **Increment ordering and dependency correctness**:
    - Does Inc N depend on something Inc N-1 didn't produce?
    - Are any dependencies missing or wrong?
    - Does any increment do too much (split candidate)?
    - Could increments run in parallel that the DAG serializes?
10. **Backwards compatibility, migration, rollback, observability**:
    are these covered for each increment that ships independently?
```

The gatherer **does not classify findings**. It reads the plan and
reports raw observations back to you; you own all MUST-FIX /
SHOULD-FIX / CONSIDER classification and the final reply. A gatherer
that returns empty or unparseable is harmless — skip it and proceed;
the deterministic review in Step 7 already produced the findings.

### Step 9 — Apply review findings

Merge the deterministic findings (Step 7) with the gatherer's raw
observations (Step 8), doing the classification yourself:

- Apply every **MUST-FIX** directly to `.plans/<slug>/plan.md`.
- Apply every **SHOULD-FIX** directly. If a SHOULD-FIX conflicts with
  a user-confirmed decision from Step 3, downgrade it to a CONSIDER
  and flag it to the user instead of applying.
- Append every **CONSIDER** under "Open questions (CONSIDER from
  review)" in the plan file.
- If any MUST-FIX changes the increment DAG, update the "Increment
  DAG" section to match — the DAG and the increments must stay
  consistent.

### Step 10 — Present to user

Print:

- The plan directory path.
- A short summary (one paragraph).
- The increment DAG.
- The architectural decisions and assumptions list.
- The CONSIDER items.

Do not start implementing. Suggest `/implement-plan` (or
`/implement-plan-audited mode=auto` for hours-long unattended runs)
when the user is ready.

## Deterministic plan checks (main path)

Check each rule against `plan.md` with available search or file-inspection tools and promote every issue
to a finding: unambiguous structural break → **MUST-FIX**; needs
judgment → **SHOULD-FIX**; nice-to-have → **CONSIDER**. Feed through
the normal merge/apply pipeline.

| Check | Signal (over plan.md) | Finding |
|---|---|---|
| **DAG ↔ sections** | An `Inc N` in "Increment DAG" has no `### Inc N` section, or a `### Inc N` section is absent from the DAG | MUST-FIX |
| **Dependency exists** | `**Depends on:**` references an `Inc N` that doesn't exist | MUST-FIX |
| **Unblocks exists** | `**Unblocks:**` references an `Inc N` that doesn't exist | MUST-FIX |
| **No forward deps** | `**Depends on:**` references an `Inc N` that appears later in the file | MUST-FIX |
| **Estimate tagged** | A `### Inc N` heading lacks `(S\|M\|L)` | MUST-FIX |
| **Done criteria** | An increment lacks `**Done criteria:**` | MUST-FIX |
| **Verification** | An increment lacks `#### Verification` | SHOULD-FIX |
| **Edge cases** | An increment lacks `#### Edge cases` | SHOULD-FIX |
| **Assumption sourced** | An assumption/decision line lacks `Source:` | SHOULD-FIX |
| **Out of scope** | Plan lacks `## Out of scope` | CONSIDER |
| **Cross-cutting** | Multi-increment plan lacks `## Cross-cutting verification` | CONSIDER |

## Rules

- The plan directory is mandatory — large features without persistent
  plans always degrade across sessions.
- Question gate first; never ask the user something the code already
  answers.
- Surface architectural assumptions alongside questions. The user
  cannot override what they don't see.
- Deterministic structural checks are the main path and always run.
  The `plan-reviewer` subagent only gathers context; it never gates
  the review.
- The gatherer is blind to `.plans/` — the orchestrator pastes the
  plan inline.
- Apply MUST-FIX and SHOULD-FIX before presenting. The user sees the
  improved plan, not the draft.
- The DAG and the increment list must stay consistent through any
  edit pass.
- Resist building everything at once. Increments are reviewable
  units; if an increment grows past one PR, split it.
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
