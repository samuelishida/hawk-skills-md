---
name: fix-bug
description: Fix a bug through hypothesis-first root cause analysis. Use research for third-party/version-specific behavior. Use when user reports a symptom needing cause found and fixed.
---

# Fix a Bug

**Step 1 — Collect symptom:** observed vs expected behavior, environment/version, logs/stack traces verbatim, reproduction steps.

**Step 2 — Form hypotheses:** list plausible causes with evidence that would confirm/disconfirm. Inspect code and update hypotheses; don't delay until list feels complete.

**Step 3 — External evidence:** use online research when error originates in node_modules/vendor/deps/stdlib, contains framework-specific strings, involves library used <3 times, depends on specific runtime version, looks like "this should work," fix would silence a warning, or recent fast-moving library version. Confirm/disconfirm hypotheses with sources.

**Step 4 — Investigate top hypothesis:** read relevant code; support or contradict; move to next if contradicted; collect focused evidence if ambiguous.

**Step 5 — Minimal fix:** add focused regression test; implement minimal fix (no refactoring/cleanup/unrelated); run focused verification; **check for same bug pattern elsewhere** (bugs travel in packs); capture/filter large output.

**Step 6 — Update common-mistakes:** if bug pattern is novel, add entry to `.agents/common-mistakes/` with symptom/cause/fix and research URL if used.

**Rules:** never skip hypothesis step; consider external evidence when heuristics match; fix is minimal (no refactoring); check for same pattern elsewhere; one-liner fixes are suspicious — surface design concern; add to common-mistakes if new.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
