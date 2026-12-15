---
name: review-large-pr
description: Review a large pull request (30+ changed files) through bounded chunks and synthesis. Check each chunk against risk patterns with available search and inspection tools; use optional independent reviewers when supported. Use when a PR is too large for one audit pass.
---

# Review a Large PR
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


The strategy: partition the PR into coherent chunks, check each chunk
against known risk patterns with available search and inspection tools,
use independent `audit-*` reviewers when supported, then synthesize
across chunks. If search is unavailable, inspect changed code manually
and report that limit. Specialist briefs and anti-bias contracts live
in the agent files.

## Process

1. **Scope and partition.** Get the file list (`git diff --name-only`,
   inline — small). Group files into review chunks of max ~10 files
   each, organized by logical coherence:
   - Same domain or entity
   - Same architectural layer (schemas, core logic, routers, triggers,
     frontend)
   - Files that import each other belong in the same chunk

   Inspect focused diffs for each file. Keep context bounded; do not
   read a large concatenated diff when per-file excerpts answer the
   question.

2. **Per-chunk review.** For each chunk, run the same pattern as
   `code-audit`:

   a. **Triage** each chunk to right-size its review domains. Use the
      `audit-triage` brief through the runtime's delegation interface
      when available. Otherwise, use `tier=standard`. Record the tier
      and continue if a reviewer fails.

   b. **Deterministic review (main path).** For each domain in the
      selected tier, check its risk patterns against the chunk. Use
      available search; if none is available, inspect changed code
      manually and report that limit. Promote supported findings to
      FIX, NOTE, or QUESTION. See `code-audit/SKILL.md` for the signal
      table.

   c. **Context gathering (optional reviewers).** Send matching
      `audit-*` role briefs to independent reviewers when delegation is
      available. If the delegation tool requires tmux and is
      unavailable, use the runtime's background or child-agent
      mechanism (for example `bg_run` with a `pi -p` child,
      `bg_delegate`, or `run_background`). Only if no separate-context
      mechanism exists, apply the relevant briefs in the main agent and
      mark the review as non-independent.

      `code-audit` is a workflow, not a reviewer role. Do not assign it
      as an independent reviewer.

      Each brief gets focused per-file excerpts, relevant standards
      and common mistakes when available, and one-line chunk context.
      Reviewers report observations; the main agent classifies them.
      A reviewer failure does not stop the chunk review.

   d. **Merge per chunk** the same way `code-audit` merges (dedupe by
      `path:line`, attach overlapping reasoning).

   **Wave semantics.** When parallel execution is available, cap
   concurrency at 3–4 chunks and finish each wave before starting the
   next. Otherwise, review chunks sequentially and report that choice.

3. **Synthesize across chunks.** After all chunk reports return:
   - **Deduplicate** — multiple chunks may flag the same cross-cutting
     issue (e.g. a shared utility used in different chunks).
   - **Resolve conflicts** — if reviewers disagree, investigate which
     is correct.
   - **Verify high-risk recommendations** yourself (schema changes,
     import changes, defensive guards).
   - **Categorize and prioritize** — correctness bugs > security >
     architecture > duplication > dead code > readability.

   Produce a consolidated report.

4. **Human approval gate.** Present the consolidated report. Explain
   total findings by category, questionable items, and cross-cutting
   themes. **Stop and wait for explicit approval.** Never auto-apply
   review findings.

5. **Implement in small batches.** After receiving approval, group
   approved items by file proximity (not by original chunk).
   Implement in batches of max 5–8 files. Run the check command after
   each batch. Fix any issues before starting the next batch.

## Rules

- The synthesis phase is non-negotiable — it catches what individual
  chunk reviews miss.
- Human approval is non-negotiable — never auto-apply findings.
- Small implementation batches are non-negotiable — monolithic
  implementation crashes or introduces cascading errors.
- Independent reviewers use `audit-*` role briefs when available.
  Do not include the goal, PR description, or branch name in reviewer
  prompts; include only the chunk excerpts, relevant standards, and
  one-line chunk context.
- Feed lessons back into `.agents/common-mistakes/` after every
  review.
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
