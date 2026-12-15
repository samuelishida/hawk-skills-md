---
name: cap
description: Stage all changes, commit with a short message that matches the repo's existing commit style, and push. Use when the user wants to ship the current diff with no fuss.
disable-model-invocation: true
---

# Cap

1. **Read state:** `git status`, `git diff --stat`, `git log -10 --oneline` (learn commit style).
2. **Match repo voice:** mirror tense, casing, length, prefix of recent commits.
3. **Draft message:** one short line summarizing the *why*. No AI attribution (`Co-Authored-By`, 🤖, etc.).
4. **Stage explicitly:** add files by name. Never `git add -A` (risks `.env`, secrets).
5. **Sanity check:** stop if staged files look like secrets; exit if tree is clean (no empty commits).
6. **Commit and push:** `git push` or `git push -u origin <branch>`. On pre-commit hook failure, fix and new commit (never `--amend`/`--no-verify`).
7. **Non-fast-forward rejection:** `git pull --rebase`, resolve conflicts if any, retry push. No merge pull, no force-push.
8. **Report:** short SHA, message, push destination — one line.

**Rules:** no `--force` to main/master; never skip hooks; never amend pushed commit; stop on rebase/merge/conflicts.

## Independent review without tmux

Delegation does not require tmux. If a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you review in the main agent, and then state that the review was not independent.
