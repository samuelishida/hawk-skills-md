---
name: fix-bug
description: Fix a bug through hypothesis-first root cause analysis. Use available research capabilities when evidence points to third-party or version-specific behavior. Use when the user reports a symptom and needs the cause found and fixed.
---

# Fix a Bug
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


## Process

### Step 1 — Collect the symptom

Ensure you have:
- Observed behavior vs expected behavior.
- Environment / version info (runtime, OS, library versions).
- Logs, stack traces, or error messages — verbatim.
- Reproduction steps if available.

### Step 2 — Form initial hypotheses

List plausible causes from the symptom and note evidence that would
confirm or disconfirm each. Keep the list proportional to the problem.
Then inspect code and update the hypotheses; do not delay investigation
until the list feels complete.

### Step 3 — Check whether external evidence is needed

Use available online research when evidence points outside the repository. Do not pause to ask whether research applies. Consider it when any of these heuristics matches:

- The error originates inside `node_modules/`, `vendor/`,
  `deps/`, a stdlib path, or any third-party package.
- The error message contains a framework- or library-specific string
  (e.g. "ECONNRESET in undici", "Postgrex.Error", "Prisma P2002",
  "Next.js dynamic = 'force-dynamic'", "React hydration mismatch").
- The bug involves a library/API the codebase has used <3 times — the
  team has not built up enough internal knowledge yet.
- Behavior depends on a specific library version, runtime version,
  Node/Bun/Erlang/Python version, OS, or platform.
- The bug looks like "this should work according to the docs."
- The fix candidate would silence a warning rather than address it —
  there's a non-zero chance the warning means something specific.
- The user is on a recent version of a fast-moving library; check the
  changelog for breaking changes.

When research is available and triggered:

- Find relevant upstream issues, discussions, documentation, or
  changelog entries. Prefer primary sources and inspect the source
  page when possible.

Fold findings back into the hypothesis list:
- If research confirms a hypothesis → upgrade its rank, note the
  source (URL + brief).
- If research adds a new hypothesis (e.g. a known bug in version X)
  → add it to the list with the source.
- If research disconfirms a hypothesis → demote or remove it.

If no heuristic matches, continue to Step 4. If research is needed but
unavailable, state what remains unverified and continue with evidence
from the repository.

### Step 4 — Investigate top hypothesis

- Read the relevant code.
- Does the evidence support or contradict the hypothesis?
- If contradicted, move to the next hypothesis.
- If still ambiguous, collect focused evidence before continuing.
  Add a targeted log or run an authorized focused check when useful.

For large search spaces, delegate investigation when the runtime
supports it and independence helps. Otherwise, inspect the relevant
areas in the main agent.

### Step 5 — Implement the minimal fix

- Add a focused regression test when appropriate and authorized.
- Implement the minimal fix — no refactoring, no cleanup, no
  unrelated improvements.
- Run focused verification when requested or required by project
  guidance. Do not claim success without evidence.
- **Check for the same bug pattern elsewhere** — bugs travel in packs.
  Search for the fingerprint across the repository and inspect focused
  matches.
- Capture or filter large output with capabilities available in the
  runtime. Use bounded excerpts for long research pages.

### Step 6 — Update common-mistakes if applicable

If the bug pattern is novel for this codebase, add an entry to
`.agents/common-mistakes/` so the next implementer doesn't recreate
it. Include the symptom, the cause, and the fix.

If online research was load-bearing for the fix, capture the URL +
brief in the common-mistake entry. Future you will not remember.

## Rules

- NEVER skip the hypothesis step — it prevents anchoring on the
  wrong cause.
- Consider external evidence when the heuristics match. If research
  tools are unavailable, identify the unknown and continue safely.
- The fix is minimal — no refactoring, no cleanup, no unrelated
  improvements.
- Bugs travel in packs — check for the same pattern elsewhere.
- If the fix is a one-liner, be suspicious. A one-liner that fixes a
  hard-to-reproduce symptom often masks a deeper design issue.
  Surface the design concern even if you ship the one-liner.
- After fixing, check `.agents/common-mistakes/` — if this bug
  pattern is new, add it (with research links if used).
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
