#!/usr/bin/env python3
"""Decide whether a skill was actually invoked, given an agent transcript.

Why this is not a grep: `pi --mode json` puts the whole `<available_skills>` catalog in the system
message, and each entry carries `<location>/…/<skill>/SKILL.md</location>`. So on Pi, every installed
skill name AND its SKILL.md path appear in every run, whether or not the skill was used. A text match
reports a 100% trigger rate for every query — the exact shape of the vendor eval bug this repo's
research brief documented (0% recall from a broken matcher, and crashed runs scored as PASS).

The reliable signal is a **tool-call event**: the model actually reading the skill file, or running a
command that does. In the pi JSON stream that is `tool_execution_start` with `toolName: "read"` and
`args.path` ending in `/<skill>/SKILL.md` (also accepted: a bash command mentioning that path, and the
`turn_end` toolCall blocks, so a partially-written stream still counts).

Exit codes: 0 = invoked, 1 = not invoked, 2 = usage error.
"""

from __future__ import annotations

import argparse
import json
import re
import sys


def _iter_dicts(obj):
    """Yield every dict anywhere inside obj (the stream nests to different depths per event)."""
    if isinstance(obj, dict):
        yield obj
        for value in obj.values():
            yield from _iter_dicts(value)
    elif isinstance(obj, list):
        for item in obj:
            yield from _iter_dicts(item)


def _skill_path_re(skill: str, prefix: str) -> re.Pattern[str]:
    # `/…/plan-small/SKILL.md` and `/…/hawk-plan-small/SKILL.md`; `$` anchors the end of the path.
    return re.compile(rf"(^|/){re.escape(prefix + skill)}/SKILL\.md$")


def detect_pi_json(text: str, skill: str, prefix: str) -> bool:
    path_re = _skill_path_re(skill, prefix)
    for line in text.splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(event, dict):
            continue
        etype = event.get("type")
        # Only tool-call shapes count. System/`message_start`/`message_end`/`agent_end` events embed
        # the catalog and are ignored by construction.
        if etype == "tool_execution_start":
            name = str(event.get("toolName") or "")
            args = event.get("args") if isinstance(event.get("args"), dict) else {}
            target = str(args.get("path") or "")
            command = str(args.get("command") or "")
            if name == "read" and path_re.search(target):
                return True
            if path_re.search(command):
                return True
            continue
        if etype == "message_update":
            ev = event.get("assistantMessageEvent") or {}
            if ev.get("type") == "toolcall_start" and str(ev.get("toolName") or "") == "read":
                # The arguments arrive in a later delta; nothing to match on yet.
                continue
            deltas = ev.get("delta") or ev.get("partial") or ""
            if isinstance(deltas, str) and path_re.search(deltas):
                return True
            continue
        if etype == "turn_end":
            for d in _iter_dicts(event):
                if "toolCall" in str(d.get("type") or "") or "name" in d and "arguments" in d:
                    name = str(d.get("name") or "")
                    arguments = d.get("arguments") if isinstance(d.get("arguments"), dict) else {}
                    if path_re.search(str(arguments.get("path") or "")):
                        return True
                    if path_re.search(str(arguments.get("command") or "")):
                        return True
    return False


def detect_text(text: str, skill: str, prefix: str, pattern: str | None) -> bool:
    if pattern:
        rx = re.compile(pattern.replace("{skill}", skill))
    else:
        rx = re.compile(
            rf"([^A-Za-z0-9_-]|^){re.escape(prefix + skill)}/SKILL\.md|/skill:{re.escape(prefix + skill)}([^A-Za-z0-9_-]|$)"
        )
    return bool(rx.search(text))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--mode", choices=("pi-json", "text"), default="pi-json")
    ap.add_argument("--skill", required=True)
    ap.add_argument("--prefix", default="")
    ap.add_argument("--pattern", default=None, help="regex override; {skill} is replaced")
    ap.add_argument("--transcript", required=True, help="file to inspect")
    args = ap.parse_args()

    try:
        with open(args.transcript, encoding="utf-8", errors="replace") as fh:
            text = fh.read()
    except OSError as exc:
        print(f"eval-detect: cannot read {args.transcript}: {exc}", file=sys.stderr)
        return 2

    if args.pattern:
        hit = detect_text(text, args.skill, args.prefix, args.pattern)
    elif args.mode == "pi-json":
        hit = detect_pi_json(text, args.skill, args.prefix)
    else:
        hit = detect_text(text, args.skill, args.prefix, None)

    return 0 if hit else 1


if __name__ == "__main__":
    sys.exit(main())
