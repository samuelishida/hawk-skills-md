#!/usr/bin/env python3
"""Validate (and optionally upgrade) SKILL.md frontmatter against the Agent Skills spec.

Why this exists: the online spec at agentskills.io and the Skills API rule set are both
strict, and several failure modes are silent (unclosed code fences hide every instruction
after them; a multi-line `description` drops the skill from the listing without an error).
`skills-ref validate` covers the naming rules; this script adds the silent-failure checks
plus the portability and size budgets this repo cares about.

Usage:
    python3 scripts/skill-lint.py                 # validate skills/ and agents/
    python3 scripts/skill-lint.py --json          # machine-readable output
    python3 scripts/skill-lint.py --add-metadata  # insert a metadata block where missing
    python3 scripts/skill-lint.py --max-lines 500 # override the body line budget

Exit codes: 0 = no errors (warnings allowed), 1 = at least one error, 2 = usage error.
"""

from __future__ import annotations

import argparse
import contextlib
import json
import os
import re
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILLS_DIR = os.path.join(ROOT, "skills")
AGENTS_DIR = os.path.join(ROOT, "agents")

NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")

# Required + optional spec fields, plus the Claude Code extension fields this repo may use.
SPEC_FIELDS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
CLAUDE_CODE_FIELDS = {
    "when_to_use",
    "argument-hint",
    "arguments",
    "disable-model-invocation",
    "user-invocable",
    "disallowed-tools",
    "model",
    "effort",
    "context",
    "agent",
    "background",
    "hooks",
    "paths",
    "shell",
}
# Subagent profile files are a different artefact from SKILL.md; they legitimately carry
# `tools`/`model` and are never validated by the Skills API.
AGENT_FIELDS = {"name", "description", "tools", "model", "metadata"}

BODY_LINE_BUDGET = 500
BODY_TOKEN_BUDGET = 5000  # spec: "< 5000 tokens recommended", measured as chars/4
DESC_MAX = 1024
NAME_MAX = 64


class Report:
    def __init__(self) -> None:
        self.errors: list[str] = []
        self.warnings: list[str] = []
        self.files = 0

    def err(self, path: str, msg: str) -> None:
        self.errors.append(f"{path}: {msg}")

    def warn(self, path: str, msg: str) -> None:
        self.warnings.append(f"{path}: {msg}")


def split_frontmatter(text: str) -> tuple[list[str], str, list[str], bool]:
    """Return (frontmatter_lines, body, leading_lines, closed).

    `closed` is False when the block opens with `---` and never closes. Callers must treat that as a
    hard error: without it, `fm` swallows the whole file and `body` becomes empty, so every body
    budget is vacuously satisfied and the single most malformed input the linter exists to catch
    passes every check.
    """
    lines = text.splitlines()
    leading: list[str] = []
    i = 0
    while i < len(lines) and lines[i].strip() == "":
        leading.append(lines[i])
        i += 1
    if i >= len(lines) or lines[i].strip() != "---":
        return [], text, leading, True
    fm: list[str] = []
    i += 1
    while i < len(lines) and lines[i].strip() != "---":
        fm.append(lines[i])
        i += 1
    if i >= len(lines):
        return fm, "", leading, False      # unclosed frontmatter
    body = "\n".join(lines[i + 1 :])
    return fm, body, leading, True


def fm_get(fm: list[str], key: str) -> str | None:
    pat = re.compile(rf"^{re.escape(key)}:[ \t]?(.*)$")
    for line in fm:
        m = pat.match(line)
        if m:
            return m.group(1).strip()
    return None


def top_level_keys(fm: list[str]) -> list[str]:
    return [m.group(1) for line in fm if (m := re.match(r"^([A-Za-z_][A-Za-z0-9_-]*):", line))]


def check_body_fences(path: str, body: str, rep: Report) -> None:
    """Flag an unclosed ``` fence.

    Heuristic, deliberately conservative: only fences at column 0 count, `~~~` fences are counted
    separately from ``` fences, and the two kinds must balance on their own. An indented fence is
    legal inside a list or block quote, and a documentation line that teaches fence syntax is content —
    counting either produced false positives on valid skills.
    """
    backtick = sum(1 for line in body.splitlines() if line.startswith("```"))
    tilde = sum(1 for line in body.splitlines() if line.startswith("~~~"))
    for char, count in (("```", backtick), ("~~~", tilde)):
        if count % 2 != 0:
            rep.err(path, f"unclosed code fence ({count} {char} markers at column 0) — everything "
                          "after an unclosed fence becomes invisible to the agent")


def check_file(path: str, *, is_agent: bool, rep: Report, max_lines: int) -> None:
    rep.files += 1
    rel = os.path.relpath(path, ROOT)
    # Per-file I/O and decode failures are reported as findings, not raised: a single latin-1 byte or
    # an unreadable file must not abort the run with a traceback (and, under --json, must not swallow
    # the whole document).
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    except (OSError, UnicodeDecodeError) as exc:
        rep.err(rel, f"cannot read file: {exc.__class__.__name__}: {exc}")
        return

    fm, body, leading, closed = split_frontmatter(text)
    if not fm:
        rep.err(rel, "no YAML frontmatter, or the opening `---` is not the file's first line")
        return
    if not closed:
        rep.err(rel, "frontmatter is never closed — no second `---` line, so body size is "
                     "unmeasurable and the whole file is treated as frontmatter")
        return
    if leading:
        rep.err(rel, "frontmatter is not the first line (Claude Code will treat the whole file as content)")

    keys = top_level_keys(fm)
    allowed = AGENT_FIELDS if is_agent else (SPEC_FIELDS | CLAUDE_CODE_FIELDS)

    name = fm_get(fm, "name")
    desc = fm_get(fm, "description")

    # ── name ────────────────────────────────────────────────────────────────────
    if not name:
        rep.err(rel, "missing required field `name`")
    else:
        if len(name) > NAME_MAX:
            rep.err(rel, f"`name` is {len(name)} chars (max {NAME_MAX})")
        if not NAME_RE.match(name):
            rep.err(rel, f"`name` {name!r} violates ^[a-z0-9]+(-[a-z0-9]+)*$")
        if re.search(r"anthropic|claude", name, re.I):
            rep.err(rel, f"`name` {name!r} contains a reserved word (anthropic/claude)")
        if "<" in name or ">" in name:
            rep.err(rel, "`name` contains XML angle brackets")
        if not is_agent:
            # Spec rule: the declared name must equal the parent directory name. install.sh relies
            # on it too (it rewrites `name:` to match the installed directory), and a mismatch is
            # what makes a directory unprovable at uninstall time.
            parent = os.path.basename(os.path.dirname(path))
            if parent and name != parent:
                rep.err(rel, f"`name` {name!r} != parent directory {parent!r} (spec requires a match)")

    # ── description ─────────────────────────────────────────────────────────────
    if not desc:
        rep.err(rel, "missing required field `description`")
    else:
        if len(desc) > DESC_MAX:
            rep.err(rel, f"`description` is {len(desc)} chars (max {DESC_MAX})")
        if "<" in desc or ">" in desc:
            rep.err(rel, "`description` contains `<` or `>` (Skills API rejects XML tags)")
        if not is_agent and " when " not in desc.lower() and not desc.lower().startswith("when "):
            rep.warn(rel, "`description` states what but not when — the description is the whole "
                          "trigger mechanism")

    # ── body budget ─────────────────────────────────────────────────────────────
    body_lines = body.count("\n") + 1 if body.strip() else 0
    body_tokens = len(body) // 4
    if body_lines > max_lines:
        rep.err(rel, f"body is {body_lines} lines (budget {max_lines}) — move detail to references/")
    if body_tokens > BODY_TOKEN_BUDGET:
        rep.err(rel, f"body is ~{body_tokens} tokens by chars/4 (budget {BODY_TOKEN_BUDGET}) — "
                     "move detail to references/")

    # ── fields ──────────────────────────────────────────────────────────────────
    # A formatter (Prettier and friends) can wrap a single-line description; Claude Code's YAML
    # parser then drops the skill from the listing with no error at all.
    for idx, line in enumerate(fm):
        if re.match(r"^description:", line):
            if not re.match(r"^description:[ \t]+\S", line):
                rep.err(rel, "`description` has no inline value")
            if idx + 1 < len(fm):
                nxt = fm[idx + 1]
                if nxt[:1] in (" ", "\t") and not nxt.strip().startswith("#"):
                    rep.err(rel, "`description` is wrapped onto a continuation line — some harnesses "
                                 "silently drop the whole skill from the listing")

    for key in keys:
        if key not in allowed:
            rep.err(rel, f"field `{key}` is not allowed here (allowed: {', '.join(sorted(allowed))})")
    if "version" in keys:
        rep.err(rel, "top-level `version` is not a spec field — use `metadata.version`")
    if "tools" in keys and not is_agent:
        rep.warn(rel, "`tools` is not a SKILL.md field in any harness (use `allowed-tools`); "
                      "harmless but ignored")
    if "argument-hint" in keys or "disable-model-invocation" in keys:
        rep.warn(rel, "Claude Code extension field — rejected by the claude.ai / Skills API packaging path")
    if keys.count("description") > 1:
        rep.err(rel, "`description` appears more than once")

    check_body_fences(rel, body, rep)

    # The agent profiles are a different artefact class, and the reason is stated in each file so a
    # reader is not surprised by `tools:`/`model:`. That convention had no enforcement.
    if is_agent and "not portable" not in text:
        rep.warn(rel, "agent profile is missing the 'not portable' notice that explains its "
                      "Claude Code-only fields")

    if "metadata" not in keys:
        rep.warn(rel, "no `metadata` block (version/owner/last-reviewed) — nothing for a staleness "
                      "policy to read")


def add_metadata(path: str) -> bool:
    """Insert a metadata block. Refuses symlinks and writes atomically (temp + os.replace)."""
    # `os.path.isfile` follows links, so a skill file symlinked outside the tree would be rewritten
    # in place. Refuse instead of following.
    if os.path.islink(path):
        raise RuntimeError(f"{path} is a symlink; refusing to rewrite through it")
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    fm, _body, _leading, closed = split_frontmatter(text)
    # Without a closing fence the insertion index would land inside the body and write YAML into prose.
    if not fm or not closed or fm_get(fm, "metadata") is not None:
        return False
    if any(line.strip() == "metadata:" for line in fm):
        return False
    lines = text.split("\n")
    # Insert after the last top-level scalar line of the frontmatter block.
    end = None
    for idx, line in enumerate(lines):
        if idx == 0:
            continue
        if line.strip() == "---":
            end = idx
            break
    if end is None:
        return False
    block = [
        "metadata:",
        '  version: "1.0"',
        "  owner: hawk-skills",
        f'  last-reviewed: "{__import__("datetime").date.today().isoformat()}"',
    ]
    lines[end:end] = block
    new_text = "\n".join(lines)
    # Atomic: a crash or a full disk must not leave a partially written SKILL.md.
    directory = os.path.dirname(path) or "."
    fd, tmp = tempfile.mkstemp(dir=directory, prefix=".skill-lint.", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(new_text)
        os.replace(tmp, path)
    except BaseException:
        with contextlib.suppress(OSError):
            os.unlink(tmp)
        raise
    return True


def check_reference(path: str, rep: Report) -> None:
    """Check a bundled reference file.

    These 1000+ lines were outside every check: `skills/*/references/*.md` is not a SKILL.md, so the
    fence and size rules never reached it — yet it is exactly where the detail moved when the bodies
    were split, which is the convention the size budgets exist to support.
    """
    rep.files += 1
    rel = os.path.relpath(path, ROOT)
    try:
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    except (OSError, UnicodeDecodeError) as exc:
        rep.err(rel, f"cannot read file: {exc.__class__.__name__}: {exc}")
        return

    check_body_fences(rel, text, rep)
    lines = text.count("\n") + 1
    if lines > 100:
        # Spec guidance for a long reference: give the reader (and the agent) a way in.
        if not re.search(r"^##\s+(contents|table of contents)", text, re.I | re.M):
            rep.err(rel, f"reference is {lines} lines with no `## Contents` section")
    if re.search(r"^name:\s*\S", text, re.M):
        rep.warn(rel, "a reference file contains a `name:` line at column 0 — it is not a SKILL.md; "
                      "frontmatter belongs in the SKILL.md only")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--json", action="store_true", help="emit machine-readable JSON")
    ap.add_argument("--add-metadata", action="store_true", help="insert a metadata block where missing")
    ap.add_argument("--max-lines", type=int, default=BODY_LINE_BUDGET)
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    targets: list[tuple[str, bool]] = []
    for base, is_agent in ((SKILLS_DIR, False), (AGENTS_DIR, True)):
        if not os.path.isdir(base):
            continue
        for entry in sorted(os.listdir(base)):
            path = os.path.join(base, entry, "SKILL.md") if not is_agent else os.path.join(base, entry)
            if os.path.isfile(path):
                targets.append((path, is_agent))

    references: list[str] = []
    if os.path.isdir(SKILLS_DIR):
        for entry in sorted(os.listdir(SKILLS_DIR)):
            ref_dir = os.path.join(SKILLS_DIR, entry, "references")
            if os.path.isdir(ref_dir):
                for name in sorted(os.listdir(ref_dir)):
                    ref = os.path.join(ref_dir, name)
                    if os.path.isfile(ref) and name.endswith(".md"):
                        references.append(ref)

    if not targets:
        print("skill-lint: no SKILL.md files found", file=sys.stderr)
        return 2

    # ── validate first ──────────────────────────────────────────────────────────
    # The rewrite used to run before validation, so a failing tree was mutated anyway and there was
    # no record of which files a failed run had touched. Check, then (only if clean) rewrite, then
    # re-check so the reported state is the post-write state.
    rep = Report()
    for path, is_agent in targets:
        check_file(path, is_agent=is_agent, rep=rep, max_lines=args.max_lines)
    for ref in references:
        check_reference(ref, rep)

    changed = 0
    if args.add_metadata:
        if rep.errors:
            print(f"skill-lint: refusing --add-metadata — {len(rep.errors)} error(s) to fix first:",
                  file=sys.stderr)
            for line in rep.errors:
                print(f"  ERROR   {line}", file=sys.stderr)
            return 1
        # Agents too: their frontmatter accepts `metadata`, and the staleness signal covered only
        # skills before, so the 7 installed agent profiles had no version, owner, or review date.
        for path, _is_agent in targets:
            if not os.path.isfile(path):
                continue
            try:
                if add_metadata(path):
                    changed += 1
            except (OSError, RuntimeError, UnicodeDecodeError) as exc:
                print(f"skill-lint: {exc}", file=sys.stderr)
                return 1
        # Re-validate the rewritten files: the metadata insert must not break anything.
        rep = Report()
        for path, is_agent in targets:
            check_file(path, is_agent=is_agent, rep=rep, max_lines=args.max_lines)
        for ref in references:
            check_reference(ref, rep)

    if args.json:
        print(json.dumps(
            {"files": rep.files, "errors": rep.errors, "warnings": rep.warnings, "metadata_added": changed},
            indent=2,
        ))
    elif not args.quiet:
        print(f"skill-lint: {rep.files} files, {len(rep.errors)} errors, {len(rep.warnings)} warnings"
              + (f", {changed} metadata blocks added" if args.add_metadata else ""))
        for line in rep.errors:
            print(f"  ERROR   {line}")
        for line in rep.warnings:
            print(f"  WARN    {line}")

    return 1 if rep.errors else 0


if __name__ == "__main__":
    sys.exit(main())
