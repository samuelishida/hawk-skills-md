# Security

Agent skills are prompt-and-script packages that run **with the privileges of the agent that loads
them** — shell, filesystem, credentials in the environment, and any network access the agent has. A
`SKILL.md` file and a repo is the entire publishing bar: there is no code signing, no security
review, and no sandbox by default. Treat a third-party skill the way you would treat a third-party
binary, not the way you treat a README.

This document covers what *this* repo ships, what it does not promise, and what to check before you
install anything — ours included.

## What this repo ships

- 17 skills under `skills/`, and 7 Claude Code subagent profiles under `agents/`.
- **Skill directories contain no executable code.** What ships inside them is Markdown plus data:
  `SKILL.md`, optional `references/*.md`, and optional `evals/*.json` + `evals/*.md`. There are no
  bundled `scripts/`, binaries, or archives, and no skill in this repo executes code fetched at run
  time. (An earlier revision of this file said "Markdown only"; that stopped being literally true
  when the eval files were added, so it is stated precisely here instead.)
- The installer (`install.sh`) writes four things: skill files into `~/.claude/skills/` (and, with
  `--portable`, a mirror into `~/.agents/skills/` or a `--agents-dir` root), the 7 subagent profiles
  into `~/.claude/agents/`, optionally an executable `~/.claude/hawk-statusline.sh`, and optionally a
  `settings.json` entry pointing at it. It does not run skill content and does not touch `PATH`.
- `scripts/` holds maintainer tools, not skill content. `scripts/run-skill-evals.sh` **does** execute
  a command: it shells out to an agent CLI per eval query. Eval-file content is passed as a single
  argv element **without a shell**, and a custom `--cmd` template is split into argv rather than
  handed to `bash -c` — so an eval file cannot inject a command. Running it still costs tokens and
  invokes a model; treat it like any other command you run on your own machine.
- `uninstall.sh` removes what the installer wrote. Ownership is **proven**, not guessed: a skill is
  removed only when a `.hawk-manifest` row still hashes to the installed `SKILL.md`, or when its
  description still matches what this repo ships (the pre-manifest install). A directory whose name
  merely looks like ours is reported and left alone.

## What we do not promise

- **No audit of third-party skills.** We do not vet, scan, or endorse anything outside this repo.
  Directories and awesome-lists that list this repo are curation, not review.
- **No security guarantee for the skills themselves.** They are instructions. Instructions can be
  wrong, stale, or harmful in an environment we did not anticipate.
- **No signing.** There is no cryptographic provenance mechanism in this ecosystem today, for this
  repo or any other. Git commit history on the canonical repository is the only provenance.

## Before you install any skill (including ours)

1. **Read `SKILL.md` and every bundled file.** Look for unexplained network calls, credential or
   environment reads, writes outside the project, `curl … | bash`-style installs, base64 blobs, and
   instructions that tell the agent to stay quiet or to skip confirmation. "Silent" and "allowlist"
   language is a red flag, not a feature.
2. **Check where it installs.** `.claude/skills/` and `.agents/skills/` are read by different
   harnesses — see the portability section in `README.md`.
3. **Prefer project scope over user scope** until you trust it, and prefer vendored copies over
   auto-updating installs.
4. **Remember that scanning is not sufficient.** Published research on malicious agent skills found
   that self-extracting and obfuscated payloads evaded every tested static scanner in over 90% of
   cases, so "my scanner said it was fine" is not a decision. Human reading plus runtime containment
   is the honest answer.

## `allowed-tools` is a grant, not a boundary

The `allowed-tools` frontmatter field pre-approves tools for the invoking turn. It does **not**
restrict which tools are available, and in Claude Code it applies to a project skill **even in a
folder you have never trusted** (workspace trust does not gate it). Do not rely on a skill's
`allowed-tools` line to make it safe.

## Operating an agent with skills installed

- Keep the installed set small. Every installed skill adds its description to the always-loaded
  listing, and overlapping descriptions cause wrong-skill activation that is hard to notice.
- Use the host's own controls: per-skill permission rules, `disable-model-invocation: true` for
  skills with side effects (this repo sets it on `cap` and `init-phoenix`), and the host's
  skill-usage diagnostics to find skills you never actually invoke.
- Run unfamiliar agents in a container or a dedicated machine — no `~/.ssh`, `~/.aws`, or keychain
  mounts, no write access to your real home directory.
- Review agent memory files after installing anything new; malicious skills can persist by editing
  memory rather than by running code.

## Health checks

```bash
scripts/skill-lint.py      # spec conformance + the silent failure modes (unclosed fences, size)
scripts/hawk-doctor.sh     # install integrity, drift between copies, stale skill review dates
```

## Reporting a vulnerability

Open an issue on the canonical repository (`gitlab.com/samuelishida/hawk-skills-md`) **without**
exploit detail, or contact the maintainer directly. We will confirm scope, then coordinate
disclosure. If the problem is in a skill you installed from somewhere else, report it there — and
assume anything it can reach is already exposed.
