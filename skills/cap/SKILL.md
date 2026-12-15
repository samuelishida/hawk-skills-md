---
name: cap
description: Stage all changes, commit with a short message that matches the repo's existing commit style, and push. Use when the user wants to ship the current diff with no fuss.
disable-model-invocation: true
---

# Cap
## Runtime portability

Tool calls, shell syntax, and paths in this skill are examples for runtimes that provide them. Use the current session's available file, search, shell, web, and delegation capabilities. Do not call a named tool that is absent from the active tool list. When a call fails, do not repeat it unchanged; respect the denial's stated scope and use another permitted interface only when that does not evade an action restriction. Delegation does not require tmux: if a tmux-bound `subagent`/spawn tool is unavailable, use the runtime's background or child-agent mechanism instead (e.g. `bg_run` with a `pi -p` child, `bg_delegate`, `run_background`, or the runtime's `task` subagent) so the reviewer still runs in a fresh, independent context. Only when no separate-context mechanism exists at all should you continue in the main agent where the role allows, and then state any loss of independent review. Use available filtering or paging for large results; no fixed tool or path is required.


Commit and push the current working tree in one shot.

## Process

1. **Read the state** — run in parallel:
   - `git status` to see what's changed and untracked
   - `git diff --stat` and `git diff --staged --stat` for the size pre-check (always inline)
   - `git log -10 --oneline` to learn the repo's commit message style

   Inspect small diffs directly. For large diffs, inspect changed files
   in bounded sections with the runtime's available repository and
   search tools. Draft the commit message from the actual changes.

2. **Match the repo's voice**:
   - Mirror tense, casing, length, and prefix conventions from recent commits
   - If recent commits are lowercase imperative ("fix banner alignment"), do that
   - If they use Conventional Commits ("feat: ..."), do that
   - If they're terse one-liners, stay terse — do not pad

3. **Draft a commit message**: one short line, summarizes the *why* of the change. No body unless the diff genuinely needs one.

   **Never include AI attribution.** No "Generated with Claude", no "🤖", no `Co-Authored-By: Claude ...` trailer, no mention of Anthropic, AI, or any model — not in the subject, not in the body, not in a trailer. Even if the repo's history contains such trailers, do not add them. The commit must read as if a human wrote it.

4. **Stage explicitly**: add the specific files you intend to commit by name. Never `git add -A` or `git add .` — that risks sweeping in `.env`, credentials, or other untracked files the user did not mean to commit.

5. **Sanity check before committing**:
   - If staged files include anything that smells like a secret (`.env*`, `*.pem`, `credentials*`, `*.key`), stop and ask
   - If the working tree is clean, say so and exit — do not create empty commits

6. **Commit and push**:
   - Commit with the drafted message
   - If the branch has no upstream, push with `-u origin <branch>`; otherwise plain `git push`
   - If pre-commit hooks fail, fix the issue and create a new commit (never `--amend`, never `--no-verify`)

7. **Handle non-fast-forward rejections** — if push is rejected because the remote moved ahead:
   - Run `git pull --rebase` to replay your local commits on top of the remote tip. This is safe — you're only rebasing **your unpushed commits**, which no one else has.
   - If the rebase hits conflicts: stop, surface the conflicting paths, and let the user resolve. Do not auto-resolve.
   - After a clean rebase, retry `git push`.
   - Do **not** fall back to a merge pull (`git pull` without `--rebase`) — that creates noisy `Merge branch 'main' of origin/...` commits, which is exactly what we're avoiding.
   - Do **not** force-push to recover from a rejection.

8. **Report**: the short SHA, the message, and the push destination. One line.

## Rules

- Never push to `main`/`master` with `--force` or `--force-with-lease`
- Never skip hooks (`--no-verify`, `--no-gpg-sign`)
- Never amend a commit that's already been pushed
- If the user is mid-rebase, mid-merge, or has conflicts, stop and surface the state instead of committing through it
- **Bounded output.** Use focused queries and bounded excerpts. Capture large output only through tools available in the runtime; do not require a fixed tool, command, or path. Never paste an unbounded capture when a narrow result answers the question.
