<div align="start">

```
   _                    _          _    _ _ _
  | |                  | |        | |  (_) | |
  | |__   __ ___      _| | __  ___| | ___| | |___
  | '_ \ / _` \ \ /\ / / |/ / / __| |/ / | | / __|
  | | | | (_| |\ V  V /|   <  \__ \   <| | | \__ \
  |_| |_|\__,_| \_/\_/ |_|\_\ |___/_|\_\_|_|_|___/
```

**blind · parallel · independent**
Opinionated [Claude Code](https://claude.com/claude-code) skills for shipping real software with AI.

[Install](#install) ·
[Skills](#skills) ·
[The idea](#the-idea-blind-parallel-independent-subagents) ·
[Conventions](#conventions)

</div>

---

## Install

One line:

```bash
curl -fsSL https://gitlab.com/samuelishida/hawk-skills-md/-/raw/main/install.sh | bash
```

Or pick which skills you want:

```bash
curl -fsSL https://gitlab.com/samuelishida/hawk-skills-md/-/raw/main/install.sh | bash -s -- --select
```

```
   ❯ [✓] code-audit
     [✓] code-audit-hardcore
     [✓] coding-process
     [ ] design-master
     [✓] fix-bug
     ...
   ↑/↓ move · space toggle · a all · n none · enter confirm
```

The installer drops every selected skill into `~/.claude/skills/`, always writes the 7 `agents/*.md`
subagent profiles into `~/.claude/agents/`, and (with `--statusline`) installs
`~/.claude/hawk-statusline.sh` plus a `settings.json` entry. Re-run any time to refresh.

Each skill's `evals/` directory is development data (queries, assertions, baselines) and is **not**
installed by default — pass `--with-evals` if you want it.

**Requirements:** `bash` **4.4 or newer** (the scripts expand possibly-empty arrays under `set -u`,
which older bash treats as an unbound-variable error — macOS `/bin/bash` is 3.2, so use Homebrew
bash or write `#!/usr/bin/env bash` against a modern one), plus `git` or `curl` for a remote
install, and `python3` for `scripts/`. `sha256sum`, `shasum`, or `openssl` is needed for the
integrity checks; if none is present, `hawk-doctor` says so instead of guessing.

Most other harnesses (Codex, Cursor, Copilot/VS Code, Gemini CLI, OpenCode, Pi) read
**`.agents/skills/`** instead, and Claude Code does **not** read that path. To install for both, add
`--portable`:

```bash
./install.sh --portable                  # also mirror every skill to ~/.agents/skills
./install.sh --agents-dir /path/to/skills  # or a directory of your choosing
```

Both destinations are derived copies of this repo; the mirror writes a manifest
(`<agents-dir>/.hawk-manifest`, `~/.agents/skills` by default) so drift between them is detectable.
The 7 `agents/*.md` subagent profiles are **Claude Code only** — they are not `SKILL.md` files and are
never mirrored.

The installer refuses to write into a non-empty mirror directory that carries no manifest, since it
cannot prove the directory is ours. If you have a mirror that predates the manifest, `--adopt` is the
documented way through it: ownership is proven per entry (a real directory holding a `SKILL.md` whose
`name` matches), only for the entries being replaced, and anything that cannot be proven aborts the run
instead of being overwritten.

Health checks (these read the checkout, so run them from a clone — `install.sh` does not install
them):

```bash
scripts/skill-lint.py        # spec conformance + the silent failure modes
scripts/hawk-doctor.sh       # install integrity, copy drift, stale skills
scripts/run-skill-evals.sh --dry-run   # validate the eval files (nothing invoked)
```

Evaluating a skill is a separate, larger topic — the method, the cost, and the honest limits are in
[`docs/evals.md`](./docs/evals.md).

The interactive flow also offers to install the **hawk statusline** (`statusline/statusline.sh`) — a compact project · branch · context-% line for Claude Code. It's optional. From a one-liner, pass `--statusline` to opt in or `--no-statusline` to skip the prompt. The script is copied to `~/.claude/hawk-statusline.sh` and `~/.claude/settings.json` is updated to point at it (jq required for safe in-place edits; otherwise the snippet is printed).

To remove what you installed, run `./uninstall.sh` from a checkout — interactive picker, with `--dry-run`, `--all`, `--prefix <p>`, and `--statusline` / `--no-statusline` flags. It matches installs by the frontmatter `name` field (falling back to the `description` for older installs), removes the `--portable` mirror and its manifest entry too, and leaves unrelated skills with colliding names alone.

## The idea: deterministic checks with optional independent review

Most audit skills use a **deterministic main path**: check the diff against known risk patterns with the runtime's search capability, then inspect relevant code. If search is unavailable, inspect the scoped files manually and state the coverage limit. Optional `audit-*` reviewers gather context in parallel when the runtime supports delegation. Each receives a **narrow brief** without the overall goal and reports observations to the main agent.

> A reviewer who knows the goal will rationalize the implementation toward the goal.
> A reviewer who only has the diff and a specialist brief evaluates the code on its own merits.

```
                ┌──────────────────┐
                │  diff / files    │
                └────────┬─────────┘
                         │
                         ▼
                ┌─────────────────┐
                │  audit-triage   │  ← optional classifier
                │ (light/std/deep)│    classifies scope, picks domains
                └────────┬────────┘
                         │
                         ▼
                ┌──────────────────────────────┐
                │  deterministic signal checks │  ← main path, uses available
                │  (logic/security/simp/arch)  │    owns the findings
                └────────┬─────────────────────┘
                         │
        ┌────────┬───────┼───────┬────────┐   (optional context
        ▼        ▼       ▼       ▼        ▼    gatherers, parallel)
   ┌───────┐ ┌──────┐ ┌─────┐ ┌──────┐ ┌──────┐
   │ logic │ │ sec  │ │simp │ │rsrch │ │ arch │  ← independent sessions,
   └───┬───┘ └──┬───┘ └──┬──┘ └──┬───┘ └──┬───┘    no plan, no goal
       │        │        │        │        │
       └────────┴────────┼────────┴────────┘
                         ▼
                   ┌───────────┐
                   │  merged   │
                   │  FIX/NOTE │  → applied (cleanup) or reported (report)
                   └───────────┘
```

Each specialist is its own `audit-*` subagent file under
`agents/`, defined once and called from every audit-using skill:

|     | Specialist             | Looks for                                                                                                                    |
| --- | ---------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| 1   | **`audit-logic`**      | off-by-one, null/NaN, empty inputs, concurrency, ordering, error paths, boundary values                                      |
| 2   | **`audit-security`**   | input validation, authn/authz, injection, XSS, SSRF, prompt injection, trust boundaries                                      |
| 3   | **`audit-simplification`** | long functions, deep nesting, dead code, duplication, names that don't match behavior                                    |
| 4   | **`audit-research`**   | verifies third-party APIs against current sources when web research is available — flags deprecated APIs and version-specific gotchas |
| 5   | **`audit-architecture`** | layer separation, file placement, import direction, type-safety, public API stability                                      |

Plus **`audit-triage`** — a small classifier that reads the diff and
picks the domain subset for the job when an independent agent is available. Light tasks get 2
domains; risky ones get all five. The triage decision is
internal — you don't see it unless you ask.

The same pattern is reused by `code-audit-hardcore`,
`implement-plan-audited`, and `review-large-pr`. The plan skills
(`plan-small`, `plan-large`) use a separate **`plan-reviewer`**
agent for their self-review pass — same shape, plan-shaped brief.

## Skills

### Planning

| Skill                                              | Job                                                                                                                                                                                                                                          |
| -------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`coding-process`](skills/coding-process/SKILL.md) | Entry point. Reads the task, routes to the right skill below.                                                                                                                                                                                |
| [`plan-small`](skills/plan-small/SKILL.md)         | One-PR change. Searches the code before asking questions, surfaces assumptions/decisions alongside questions, writes `.plans/<slug>/plan.md`, then runs an independent self-review subagent that improves the plan before showing it to you. |
| [`plan-large`](skills/plan-large/SKILL.md)         | Multi-PR feature. Same code-search-first question gate, plus an increment DAG and explicit ordering review.                                                                                                                                  |
| [`review-plan`](skills/review-plan/SKILL.md)       | Adversarial review of a plan file.                                                                                                                                                                                                           |

### Execution

| Skill                                                              | Job                                                                                                                                              |
| ------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| [`implement-plan`](skills/implement-plan/SKILL.md)                 | Execute an approved plan, increment by increment. Runs independent increments in parallel when the runtime supports delegation.                      |
| [`implement-plan-audited`](skills/implement-plan-audited/SKILL.md) | Same, with risk-pattern checks at strategic checkpoints and optional independent reviewers. `audit-triage` right-sizes per checkpoint. `mode=auto` runs unattended for hours; falls back to manual on repeated failure. |

### Quality

| Skill                                                        | Job                                                                                                                                                                                                                           |
| ------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`code-audit`](skills/code-audit/SKILL.md)                   | Deterministic risk-pattern checks with available search; optional `audit-*` reviewers gather context. `mode=report` (default) or `cleanup`. `tier=auto\|light\|standard\|deep` to right-size or force the domain subset.                                        |
| [`code-audit-hardcore`](skills/code-audit-hardcore/SKILL.md) | Same scope as `code-audit`, expanded to tangibly-related code (setup, wiring, siblings). Always-improve posture: when there's a choice between leaving relevant code as-is and improving it, it improves. Big refactors route through `/plan-small` or `/plan-large`. |
| [`fix-bug`](skills/fix-bug/SKILL.md)                         | Hypothesis-first root cause analysis. Uses available external research when evidence points to third-party or version-specific behavior. |
| [`refactor`](skills/refactor/SKILL.md)                       | One-dimension refactors: readability, modularity, performance, type safety, dedup.                                                                                                                                            |
| [`remove-code`](skills/remove-code/SKILL.md)                 | Trace-then-delete for features, dead code, dropped deps.                                                                                                                                                                      |
| [`review-large-pr`](skills/review-large-pr/SKILL.md)         | Chunked review of 30+ file PRs (risk-pattern checks per chunk, optional gatherers).                                                                                                                                    |

### Discovery & meta

| Skill                                            | Job                                                                              |
| ------------------------------------------------ | -------------------------------------------------------------------------------- |
| [`learn-system`](skills/learn-system/SKILL.md)   | Explore and explain a system — entry points, mental model, traced scenarios.     |
| [`design-master`](skills/design-master/SKILL.md) | Design system from first principles — color, typography, spacing, motion.        |
| [`init-phoenix`](skills/init-phoenix/SKILL.md)   | Bootstrap a Docker-based Phoenix project with the BEAM/macOS gotchas pre-solved. |

### Compounding

| Skill                                        | Job                                                                                                                              |
| -------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| [`compound`](skills/compound/SKILL.md)       | Closes the Plan→Work→Review→Compound loop. Deterministically extracts learnings (the three golden questions) into `.agents/learnings/` so the next plan starts smarter. Auto-runs at the end of `implement-plan` / `implement-plan-audited`. |

### Git

| Skill                            | Job                                                                                                  |
| -------------------------------- | ---------------------------------------------------------------------------------------------------- |
| [`cap`](skills/cap/SKILL.md)     | Stage, commit with a short message matching the repo's commit style, and push. No fuss.             |

## Quick taste

Once installed, just type:

```
/coding-process       ← let it route the task
/plan-small           ← one-PR change
/plan-large           ← multi-PR feature
/code-audit           ← review a diff
/code-audit-hardcore  ← aggressive cleanup of the changes + tangibly-related code
/implement-plan-audited mode=auto   ← hours of unattended execution
/fix-bug              ← hypothesis-first bug fix
/compound             ← capture learnings after a completed cycle
```

Read any skill's full prompt at `~/.claude/skills/<name>/SKILL.md`. Fork it, change anything you don't like.

## Conventions

These skills assume four lightweight conventions:

| Path                       | What it is                                                                   |
| -------------------------- | ---------------------------------------------------------------------------- |
| `.plans/<slug>/plan.md`    | Plan files. `plan-*` writes them; `implement-plan*` reads them.              |
| `.agents/standards/`       | Your house conventions. Skills look up `index.yml` and read what's relevant. |
| `.agents/common-mistakes/` | Repo-specific gotchas. Same lookup pattern.                                  |
| `.agents/learnings/`       | Compounded knowledge. `compound` writes them; `plan-*`/`implement-*` read them. Same `index.yml` lookup pattern. |

The `index.yml` files are plain YAML with topic → file mappings. Bootstrap them empty; the skills will tell you when they want one.

The project check command (`bun run c`, `pnpm typecheck`, `mix test`, etc.) is looked up — never assumed.

**These are hard dependencies, not suggestions.** A skill in a repo that has no `.agents/standards/`
or no `index.yml` simply proceeds without them: the lookup silently returns nothing and the skill
runs on its defaults. If you want the lookup to be enforced, create the directories (empty is
fine) or state the requirement in your `AGENTS.md`.

### Cross-tool portability and `SKILL.md`

These skills are written to the [Agent Skills](https://agentskills.io) format: `name` +
`description` frontmatter, and a body that stays under 500 lines with detail pushed into a sibling
`references/` directory (`design-master` and `init-phoenix` do this). That subset loads unchanged in
Claude Code, Codex, Cursor, Copilot/VS Code, Gemini CLI, OpenCode and Pi.

What does **not** travel:

| Thing | Where it works | Note |
| --- | --- | --- |
| `agents/*.md` profiles (`tools:`, `model:`) | Claude Code only | A different artefact from `SKILL.md`; the Skills API rejects those fields |
| `~/.claude/agents/<name>.md` references in skill bodies | Claude Code only | Other harnesses report the path as missing |
| Tool names in examples (`Read`, `Grep`, `Bash`) | Claude Code names | Treat as capability examples and use the equivalent available in the current runtime |
| `disable-model-invocation` | Claude Code, Cursor, VS Code, Pi | Not in the spec table, but widely implemented |
| `metadata:` (`version` / `owner` / `last-reviewed`) | **Deliberately absent** | Not a spec field, and the claude.ai / Skills API packaging path rejects frontmatter it does not know. Staleness reads git history instead |

Installed paths differ per harness, which is why `--portable` exists:
`.agents/skills/` is read by Codex, Cursor, Copilot/VS Code, Gemini CLI, OpenCode and Pi;
`.claude/skills/` is read by Claude Code, Cursor, Copilot/VS Code and OpenCode. Neither is universal.

### Description style

Every `description` states **what** the skill does and **when** to use it, because the description is
the entire trigger mechanism — it is the only text loaded for every installed skill, and a vague one
is the single most common reason a skill never fires.

The point of view is deliberately mixed, and that is a documented conflict rather than an oversight:
Anthropic's authoring guide says "always write in third person" while the Agent Skills standard's own
description guide says "use imperative phrasing". Both pages are live, neither adjudicates, so we
optimise for trigger keywords ("Use when the user…") and leave the grammar alone.

### Staleness

`scripts/hawk-doctor.sh` reports skills whose **last commit** is older than 90 days, because skills rot
like documentation — the product, the model, and the platform all move. The date comes from git, not
from the file: it used to live in `metadata.last-reviewed`, which meant (a) the packaging path rejected
the frontmatter, and (b) the date could be edited to look fresh without anything changing. A commit date
cannot be forgotten. `compound` is the loop that keeps it honest: after a work cycle it writes what the
cycle taught into `.agents/learnings/`.

### Security

Skills run with the agent's privileges: shell, filesystem, credentials. There is no signing and no
sandbox, in this repo or anywhere else in the ecosystem. `allowed-tools` is a grant, not a boundary,
and workspace trust does not gate it. Read a skill before you install it — every skill, including
these. See [SECURITY.md](./SECURITY.md) for what this repo ships, what it does not promise, and the
pre-install checklist.

### Bounded output

Large outputs consume context and make relevant details harder to find. Prefer focused queries and
bounded excerpts. When a command, API, or page returns too much data, use pagination, filtering, or
output capture supported by the current runtime. Keep temporary captures only when useful, and use
paths the runtime can access. Do not require Bash, `rg`, a tool named `Read`, fixed line-offset
parameters, or a particular temporary directory. Never paste a full capture when a narrow excerpt
answers the question.

This rule applies to search results, diffs, build and test logs, fetched pages, and delegated work.
Subagents receive relevant excerpts and use the same bounded-output principle with their own tools.

## Layout

```
hawk-skills/
├── install.sh           # one-shot installer (TUI + curl-pipe support)
├── uninstall.sh         # interactive uninstaller
├── README.md
├── SECURITY.md          # threat model, pre-install checklist, reporting
├── LICENSE
├── .gitlab-ci.yml       # lint + shell syntax + eval-file validation
├── scripts/
│   ├── skill-lint.py    # spec conformance + silent-failure checks
│   ├── hawk-doctor.sh   # install integrity, copy drift, staleness
│   ├── run-skill-evals.sh  # trigger-eval runner (costs tokens; --dry-run is free)
│   └── eval-detect.py   # decides whether a transcript shows an actual invocation
├── docs/
│   └── evals.md         # eval method, cost, and limits
├── statusline/
│   └── statusline.sh    # optional Claude Code statusline
├── agents/              # Claude Code subagent profiles (one .md per agent)
│   ├── audit-triage.md  # optional scope classifier
│   ├── audit-logic.md   # specialist briefs — referenced by skills
│   └── ...
└── skills/
    ├── code-audit/
    │   ├── SKILL.md
    │   └── evals/       # trigger queries + task cases (not installed by default)
    ├── design-master/
    │   ├── SKILL.md
    │   └── references/  # foundations · system · execution
    ├── init-phoenix/
    │   ├── SKILL.md
    │   └── references/  # docker · makefile · credo · standards
    └── ...
```

The audit-style skills (`code-audit`, `code-audit-hardcore`,
`implement-plan-audited`, `review-large-pr`) use the `audit-*` role
briefs when delegation is available. The plan skills (`plan-small`,
`plan-large`) use `plan-reviewer` in the same way. Claude Code installs
these briefs as agents. Other runtimes can pass a brief through their
own delegation interface or do the review in the main agent. Each
brief defines its role, anti-bias rules, and output format once.
Install-time `--prefix` still rewrites Claude agent filenames and
references for namespaced installs.

## License

MIT — see [LICENSE](./LICENSE).
