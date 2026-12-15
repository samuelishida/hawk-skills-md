---
name: plan-small
description: Plan a small, single-PR change. Writes a technical plan under `.plans/`, asks only questions the code cannot answer, surfaces assumptions, and reviews the plan before showing it. Use when the user asks for a plan or design needs review before implementation.
---

# Plan a Small Feature
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


Small does not mean shallow. The output of this skill is a technical plan
with concrete signatures, data shapes, and verification steps — detailed
enough that an implementer in a fresh session can execute without
re-deriving design decisions.

The skill enforces three quality gates:

1. **Question gate** — the skill asks only what the code can't answer, and
   bundles core assumptions/decisions alongside its questions so the user
   can override them before the plan is written.
2. **File output** — the plan is always written to `.plans/<slug>/plan.md`.
3. **Self-improving review** — after writing the plan, a fresh, blind
   review subagent critiques it. The skill applies its MUST-FIX/SHOULD-FIX
   findings to the file, then presents the improved plan to the user.

## Process

### Step 1 — Understand intent

Read the user's description carefully. Identify WHAT they want, not HOW
to build it. Capture in your head the explicit requirements and the
implicit ones (scale, error tolerance, observability, etc.).

### Step 2 — Load context

- Relevant standards from `.agents/standards/` (check `index.yml`).
- Relevant common-mistakes from `.agents/common-mistakes/`
  (check `index.yml`).
- Relevant learnings from `.agents/learnings/` (check `index.yml`,
  then the files whose `Reuse` mentions this plan's files/domains).
- The project check command (look it up — do not assume).

### Step 3 — Question gate (search code, then ask)

Generate the top 3–6 questions whose answers will shape the plan. For
**each** question:

1. **Search the code first**. Use the available code-search and file-inspection capabilities. Look for:
   - Existing functions, helpers, or utilities that the answer would
     dictate.
   - Config files, schemas, types, or migrations that fix the answer.
   - Existing patterns in neighboring features.

   For searches that may return many hits, narrow the query or use available pagination, filtering, or output capture. Do not require a specific search tool, reader, or temporary path.
2. If the answer is in the code, **do not ask the user**. Record it in
   the plan as `Answered from code: <answer> — see <file:line>`.
3. If the answer is not in the code, hold the question for the user.

Then, use the runtime's question mechanism once to present **both**:

- The remaining questions.
- The **core assumptions and decisions** the skill is currently
  planning to take. Frame each assumption as a confirmable choice. The
  user can override any of them. Examples:
  - "I'm planning to add the new field as nullable for backward compat
    — confirm or override."
  - "I'm assuming validation should reuse `lib/validators.ts`'s
    `validate(...)` — confirm or override."
  - "I'm planning to put the new endpoint under `/api/v1/widgets` —
    confirm or override."

If there are no questions and no non-trivial assumptions, skip
user question and proceed.

### Step 4 — Write the plan to file

Slug rule: derive a kebab-case slug from the user's request, ≤4 words.
If `.plans/<slug>/` already exists, append `-2`, `-3`, etc.

Plan path: `.plans/<slug>/plan.md`. Create the directory first.

The plan file must contain, in this order:

```markdown
# {{Title}}

## Context
Why this change. What problem it solves. Intended outcome.

## Assumptions and decisions
- Decision: <decision>. Source: code @ <file:line> | user-confirmed | default.
- Assumption: <assumption>. Source: …
- … (every non-trivial assumption from Step 3 ends up here, including the
  ones that came back from the code search)

## Files to touch
For each file, with concrete signatures and shapes:

### path/to/file.ext
- What changes: <one line>
- Function(s): <signatures being added or modified>
- Data shapes: <input/output types or pseudo-schema>
- Integration points: <what calls this / what this calls>
- Error paths: <what can fail and how it's handled>

## Edge cases
- <case>: <expected behavior>
- …

## Verification
- Run: <check command>
- Tests to add/update: <names + what they assert>
- Manual: <browser steps, API calls, etc.>
- Done criteria: <one-line, observable>

## Standards / common-mistakes referenced
- <path> — why it applies

## Estimated scope
S | M | L

## Open questions (CONSIDER from review)
- … (filled in by the self-review pass; empty initially)
```

### Step 5 — Review the plan

After writing the plan, use an independent reviewer when the runtime
provides one. The `plan-reviewer` profile shipped here targets Claude
Code; other runtimes can use their equivalent reviewer with the same
rubric. If no independent reviewer is available, first try the runtime's
background or child-agent delegation (for example `bg_run` with a
`pi -p` child, `bg_delegate`, or `run_background`) instead of assuming
delegation requires tmux. Only if no separate-context mechanism exists,
review the plan in the main agent and label that review as
non-independent. Continue either way.
Provide the reviewer with the plan and relevant standards/common-mistakes.
When delegation is available, send the reviewer prompt below through
the current runtime's interface.

Reviewer prompt:

```
## Plan content

{{paste full plan.md content here}}

## Standards (pasted inline)

{{full content of relevant .agents/standards/ files}}

## Common mistakes (pasted inline)

{{full content of relevant .agents/common-mistakes/ files}}
```

Single-PR plans don't need the multi-increment DAG check, so no
extra Posture block is needed here.

### Step 6 — Apply review findings to the plan file

When review findings are available:

- Apply every **MUST-FIX** directly to `.plans/<slug>/plan.md`.
- Apply every **SHOULD-FIX** directly. If a SHOULD-FIX conflicts with a
  user-confirmed decision from Step 3, downgrade it to a CONSIDER and
  flag it to the user instead of applying.
- Append every **CONSIDER** under "Open questions (CONSIDER from
  review)" in the plan file.

### Step 7 — Present to user

Print:

- The plan path.
- A short summary (one paragraph).
- The list of assumptions/decisions surfaced in Step 3.
- The list of CONSIDER items appended in Step 6.

Do not start implementing. The user reviews the plan, then decides
whether to invoke `/implement-plan` or `/implement-plan-audited`.

## Triggers for review beyond the self-review subagent

Before implementation begins, surface for human review if the change
involves:

- Database schema changes.
- Touches 3+ files the user didn't write.
- Affects auth/payments/security boundaries.
- Public API changes.

The self-review subagent does not gate implementation — only the user
does.

## Rules

- Always write the plan to `.plans/<slug>/plan.md`. Even for the
  smallest changes. The file is the source of truth.
- Never ask a question whose answer is in the code. Search first.
- Always surface assumptions/decisions alongside questions — the user
  cannot override what they don't see.
- The review subagent is fresh and blind to `.plans/`. The orchestrator
  pastes the plan content inline.
- Apply MUST-FIX and SHOULD-FIX before showing the user. The user sees
  the improved plan, not the first draft.
- If the plan reveals scope >1 PR, stop and suggest `/plan-large`.
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
