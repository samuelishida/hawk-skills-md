#!/usr/bin/env bash
# run-skill-evals — trigger evals for the skills in this repo.
#
# Answers "does the skill fire?" by running each query N times against an agent CLI and scoring a
# trigger RATE (the spec's method: >=3 runs per query, pass at >= 0.5). Task evals live in each
# skill's evals/cases.md and are run by hand — they need judgment and a with/without baseline.
#
# DETECTION MODEL — read this before trusting a number.
#   A skill counts as invoked only when the transcript shows the model LOADING the skill file
#   (`<name>/SKILL.md`) or the user invoking it by command (`/skill:<name>`). It is deliberately not
#   a name search: `pi --mode json` embeds the whole `<available_skills>` catalog in the system
#   message, so every installed skill name appears in every run, and a name search reports a 100%
#   trigger rate for any query. If your host reports invocation differently, override the pattern
#   with --detect-pattern (use {skill} as the placeholder).
#
# This COSTS TOKENS. 36 queries x 3 runs = 108 agent invocations per skill, 324 for all three.
# Use --skill and one --split to start. --dry-run validates the eval files and invokes nothing.
#
# Usage:
#   scripts/run-skill-evals.sh --dry-run
#   scripts/run-skill-evals.sh --skill plan-small --runs 3 --split validation
#   scripts/run-skill-evals.sh --all --json
#   scripts/run-skill-evals.sh --skill code-audit --prefix hawk-      # match a prefixed install
#   scripts/run-skill-evals.sh --skill cap --cmd 'my-agent run --prompt {query}'
#
# --cmd is split on whitespace and executed WITHOUT a shell, with {query} substituted as a single
# argument. There is no shell interpretation, so an eval file cannot inject a command.
#
# Exit: 0 = all queries met the threshold, 1 = at least one query below it or an invocation failed,
#       2 = usage error. With --dry-run: 0 = eval files valid, 1 = invalid.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

AGENT="pi"
RUNS=""
SPLIT="all"
DRY_RUN=0
JSON=0
SKILLS=()
CMD_TEMPLATE=""
DETECT_PATTERN=""
DETECT_MODE=""
PREFIX=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skill)  [[ $# -lt 2 ]] && { echo "run-skill-evals: --skill needs a value" >&2; exit 2; }
              SKILLS+=("$2"); shift 2 ;;
    --all)    SKILLS=(); shift ;;
    --runs)   [[ $# -lt 2 ]] && { echo "run-skill-evals: --runs needs a value" >&2; exit 2; }
              RUNS="$2"; shift 2 ;;
    --split)  [[ $# -lt 2 ]] && { echo "run-skill-evals: --split needs train|validation|all" >&2; exit 2; }
              SPLIT="$2"; shift 2 ;;
    --agent)  [[ $# -lt 2 ]] && { echo "run-skill-evals: --agent needs pi|claude" >&2; exit 2; }
              AGENT="$2"; shift 2 ;;
    --cmd)    [[ $# -lt 2 ]] && { echo "run-skill-evals: --cmd needs a template containing {query}" >&2; exit 2; }
              CMD_TEMPLATE="$2"; shift 2 ;;
    --prefix) [[ $# -lt 2 ]] && { echo "run-skill-evals: --prefix needs a value" >&2; exit 2; }
              PREFIX="$2"; shift 2 ;;
    --detect-pattern)
              [[ $# -lt 2 ]] && { echo "run-skill-evals: --detect-pattern needs a value" >&2; exit 2; }
              DETECT_PATTERN="$2"; shift 2 ;;
    --detect-mode) [[ $# -lt 2 ]] && { echo "run-skill-evals: --detect-mode needs pi-json|text" >&2; exit 2; }
              DETECT_MODE="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    --json)    JSON=1; shift ;;
    -h|--help) sed -n '2,30p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "run-skill-evals: unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$SPLIT" in
  train|validation|all) ;;
  *) echo "run-skill-evals: bad --split '$SPLIT' (want train|validation|all)" >&2; exit 2 ;;
esac

# Validated up front: an unvalidated value here used to reach an arithmetic expansion and produce a
# page of tracebacks while still exiting 0.
if [[ -n "$RUNS" ]] && ! [[ "$RUNS" =~ ^[1-9][0-9]*$ ]]; then
  echo "run-skill-evals: --runs must be a positive integer (got '$RUNS')" >&2
  exit 2
fi
if [[ -n "$CMD_TEMPLATE" && "$CMD_TEMPLATE" != *"{query}"* ]]; then
  echo "run-skill-evals: --cmd must contain the {query} placeholder" >&2
  exit 2
fi

# ─── invocation ────────────────────────────────────────────────────────────────

# Split the --cmd template once, at parse time. `read -a` honours quoting-free whitespace splitting
# and performs no glob expansion, so the resulting words are passed to exec directly.
if [[ -n "$CMD_TEMPLATE" ]]; then
  read -r -a CMD_ARGS <<<"$CMD_TEMPLATE"
fi

invoke() { # invoke <query> <outfile>; returns non-zero when the agent CLI fails
  local query="$1" out="$2"
  if [[ -n "$CMD_TEMPLATE" ]]; then
    local -a argv=()
    local w
    for w in "${CMD_ARGS[@]}"; do
      argv+=("${w//\{query\}/$query}")
    done
    "${argv[@]}" >"$out" 2>&1
  elif [[ "$AGENT" == "pi" ]]; then
    pi --mode json -p "$query" >"$out" 2>&1
  else
    # `--print` + `--output-format stream-json` REQUIRES `--verbose`. Without it Claude Code exits
    # with an error that the runner would capture as the "transcript", so every query would score 0
    # hits and the whole run would be meaningless.
    claude -p "$query" --output-format stream-json --verbose >"$out" 2>&1
  fi
}

# ─── detection ─────────────────────────────────────────────────────────────────
# Detection lives in scripts/eval-detect.py, not in a grep: the pi JSON stream embeds the whole
# <available_skills> catalog (including each skill's SKILL.md path) in every run, so only a real
# tool-call event proves invocation. See that file for the full reasoning.
DETECTOR="$SCRIPT_DIR/eval-detect.py"
if [[ ! -f "$DETECTOR" ]]; then
  echo "run-skill-evals: missing $DETECTOR" >&2
  exit 2
fi

if [[ -z "$DETECT_MODE" ]]; then
  # pi's JSON stream is parseable event-by-event; anything else gets the text heuristic.
  if [[ -z "$CMD_TEMPLATE" && "$AGENT" == "pi" ]]; then DETECT_MODE="pi-json"; else DETECT_MODE="text"; fi
fi
if [[ -n "$DETECT_PATTERN" ]]; then DETECT_MODE="text"; fi

# Returns 0 when the transcript shows the skill being invoked.
detect_hit() { # detect_hit <skill> <transcript>
  local -a argv=(--mode "$DETECT_MODE" --skill "$1" --transcript "$2")
  [[ -n "$PREFIX" ]] && argv+=(--prefix "$PREFIX")
  [[ -n "$DETECT_PATTERN" ]] && argv+=(--pattern "$DETECT_PATTERN")
  python3 "$DETECTOR" "${argv[@]}"
}

# Human-readable description of the active signal, for the dry-run banner.
detect_description() {
  if [[ -n "$DETECT_PATTERN" ]]; then
    printf 'text regex: %s' "$DETECT_PATTERN"
  elif [[ "$DETECT_MODE" == "pi-json" ]]; then
    printf 'pi tool-call events (read of %s<skill>/SKILL.md, or a bash command naming it)' "$PREFIX"
  else
    printf 'text regex: ([^A-Za-z0-9_-]|^)%s<skill>/SKILL\\.md or /skill:%s<skill>' "$PREFIX" "$PREFIX"
  fi
}

# ─── discover eval files ───────────────────────────────────────────────────────

shopt -s nullglob
if (( ${#SKILLS[@]} == 0 )); then
  for f in "$ROOT"/skills/*/evals/trigger-queries.json; do
    SKILLS+=("$(basename "$(dirname "$(dirname "$f")")")")
  done
fi

if (( ${#SKILLS[@]} == 0 )); then
  echo "run-skill-evals: no eval files found under skills/*/evals/" >&2
  exit 2
fi

# ─── validate + plan ───────────────────────────────────────────────────────────

python_validate() { # python_validate <json> <split> <expected-skill> → "skill|runs|querycount"
  python3 - "$1" "$2" "$3" <<'PY'
import json, sys
path, split, expected = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    data = json.load(open(path, encoding="utf-8"))
except Exception as exc:                       # noqa: BLE001
    print(f"INVALID {path}: {exc}")
    sys.exit(1)

problems = []
for key in ("skill", "train", "validation"):
    if key not in data:
        problems.append(f"missing key '{key}'")
# The declared skill must match the directory, or every measurement is attributed to the wrong
# skill and the results look plausible anyway.
if data.get("skill") != expected:
    problems.append(f"declares skill '{data.get('skill')}' but lives in skills/{expected}/ — "
                    "must match, or results are attributed to the wrong skill")
sections = ("train", "validation") if split == "all" else (split,)
count = 0
for section in sections:
    body = data.get(section) or {}
    for direction in ("should_trigger", "should_not_trigger"):
        items = body.get(direction)
        if not isinstance(items, list) or not items:
            problems.append(f"{section}.{direction} is empty")
            continue
        for item in items:
            if not isinstance(item, str) or not item.strip():
                problems.append(f"{section}.{direction} has a blank entry")
            elif "\t" in item or "\n" in item:
                # The runner reads queries with IFS=$'\t' and one query per line.
                problems.append(f"{section}.{direction} entry contains a tab or newline: {item[:40]!r}")
        count += len(items)
    if len(body.get("should_trigger") or []) < 4 or len(body.get("should_not_trigger") or []) < 4:
        problems.append(f"{section} has too few queries "
                        f"({len(body.get('should_trigger') or [])} trigger / "
                        f"{len(body.get('should_not_trigger') or [])} near-miss)")
try:
    raw_runs = data.get("runs_per_query", 3)
    runs = int(raw_runs)
except (TypeError, ValueError):
    runs = 0
if runs < 1:
    # `data.get("runs_per_query") or 3` used to turn a literal 0 into 3, silently accepting a broken
    # file. 0, -1, "abc" and "" are all rejected now.
    problems.append(f"runs_per_query must be a positive integer (got {data.get('runs_per_query')!r})")

# The eval files declare `trigger_threshold`; nothing read it before, so editing it changed nothing.
try:
    threshold = float(data.get("trigger_threshold", 0.5))
except (TypeError, ValueError):
    threshold = -1.0
if not 0.0 < threshold <= 1.0:
    problems.append(f"trigger_threshold must be in (0, 1] (got {data.get('trigger_threshold')!r})")
elif threshold == 1.0:
    # The near-miss direction fails on `rate > threshold`, so 1.0 can never produce a FALSE-TRIGGER.
    # Legal, but it silently disables half the eval.
    problems.append("trigger_threshold 1.0 makes the should-not-trigger half vacuous "
                    "(nothing can exceed it) — use < 1.0")

if problems:
    print("INVALID " + path + ": " + "; ".join(problems))
    sys.exit(1)
# Report the DIRECTORY name, not the JSON field: the path is rebuilt from this value, and a
# mismatched field used to point the lookup at a file that may not exist (latent silent skip).
print(f"{expected}|{runs}|{count}|{threshold}")
PY
}

invalid=0
INVALID_MSGS=()
PLAN=()
for skill in "${SKILLS[@]}"; do
  f="$ROOT/skills/$skill/evals/trigger-queries.json"
  if [[ ! -f "$f" ]]; then
    INVALID_MSGS+=("no eval file for '$skill' ($f)")
    invalid=1
    continue
  fi
  if ! line="$(python_validate "$f" "$SPLIT" "$skill")"; then
    INVALID_MSGS+=("$line")
    invalid=1
    continue
  fi
  PLAN+=("$line")
done

if (( invalid )) || (( ${#PLAN[@]} == 0 )); then
  if (( JSON )); then
    # A JSON consumer must never receive a half-valid payload plus plain-text diagnostics.
    python3 -c '
import json, sys
print(json.dumps({"error": "eval files failed validation", "details": sys.argv[1:]}, indent=2))
' "${INVALID_MSGS[@]:-no eval files matched}"
  else
    for m in "${INVALID_MSGS[@]}"; do echo "run-skill-evals: $m" >&2; done
    echo "run-skill-evals: eval files failed validation" >&2
  fi
  exit 1
fi

if (( DRY_RUN )); then
  total=0
  echo "run-skill-evals (dry run) — nothing invoked"
  for line in "${PLAN[@]}"; do
    IFS='|' read -r skill runs count _thr <<<"$line"
    effective="${RUNS:-$runs}"
    invocations=$((count * effective))
    total=$((total + invocations))
    printf '  %-18s %-10s %3d queries x %d runs = %3d invocations\n' \
      "$skill" "[$SPLIT]" "$count" "$effective" "$invocations"
  done
  echo "  ${#PLAN[@]} skill(s), $total agent invocations planned"
  echo "  detection ($DETECT_MODE): $(detect_description)"
  if [[ "$DETECT_MODE" == "text" && "$AGENT" == "pi" && -z "$DETECT_PATTERN" ]]; then
    echo "  NOTE: text mode on a pi JSON stream over-reports — the catalog contains every skill"
    echo "        name and path. Prefer the default pi-json mode."
  fi
  echo
  echo "  Reminder: this costs tokens and time. Detection is a proxy — see DETECTION MODEL at the top"
  echo "            of this script, and docs/evals.md, before trusting a rate."
  exit 0
fi

# ─── run ───────────────────────────────────────────────────────────────────────

if [[ -z "$CMD_TEMPLATE" ]] && ! command -v "$AGENT" >/dev/null 2>&1; then
  echo "run-skill-evals: agent CLI '$AGENT' not found (use --cmd to supply your own)" >&2
  exit 2
fi

tmp="$(mktemp -d -t hawk-evals.XXXXXX)"
trap 'rm -rf "$tmp"' EXIT INT TERM

overall_fail=0
invocations_failed=0
RESULT_ROWS=()

for line in "${PLAN[@]}"; do
  IFS='|' read -r skill default_runs _count threshold <<<"$line"
  effective="${RUNS:-$default_runs}"
  jf="$ROOT/skills/$skill/evals/trigger-queries.json"

  while IFS=$'\t' read -r section expect query; do
    [[ -n "${query:-}" ]] || continue
    hits=0
    for ((r = 1; r <= effective; r++)); do
      transcript="$tmp/${skill}.${r}.log"
      if ! invoke "$query" "$transcript"; then
        invocations_failed=$((invocations_failed + 1))
      fi
      detect_hit "$skill" "$transcript"
      case $? in
        0) hits=$((hits + 1)) ;;
        1) : ;;                       # not invoked
        *) invocations_failed=$((invocations_failed + 1)) ;;   # detector could not read the file
      esac
    done
    # awk rather than a shell/python division: no crash path, and `effective >= 1` is guaranteed.
    # `threshold` comes from the eval file (default 0.5) so a per-skill tuning actually takes effect.
    pass_ok="$(awk -v h="$hits" -v n="$effective" -v t="$threshold" 'BEGIN{print (h/n >= t) ? 1 : 0}')"
    fail_ok="$(awk -v h="$hits" -v n="$effective" -v t="$threshold" 'BEGIN{print (h/n <= t) ? 1 : 0}')"
    verdict="ok"
    if [[ "$expect" == "yes" && "$pass_ok" == "0" ]]; then
      verdict="MISS"; overall_fail=1
    fi
    if [[ "$expect" == "no" && "$fail_ok" == "0" ]]; then
      verdict="FALSE-TRIGGER"; overall_fail=1
    fi
    RESULT_ROWS+=("$(printf '%s\t%s\t%s\t%s\t%s\t%s' \
      "$skill" "$section" "$expect" "$hits" "$effective" "$verdict")")
  done < <(python3 - "$jf" "$SPLIT" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
split = sys.argv[2]
sections = ("train", "validation") if split == "all" else (split,)
for section in sections:
    body = data.get(section) or {}
    for q in body.get("should_trigger") or []:
        print(f"{section}\tyes\t{q}")
    for q in body.get("should_not_trigger") or []:
        print(f"{section}\tno\t{q}")
PY
)
done

if (( JSON )); then
  if (( ${#RESULT_ROWS[@]} == 0 )); then
    printf '{"results":[],"invocations_failed":%d}\n' "$invocations_failed"
  else
    printf '%s\n' "${RESULT_ROWS[@]}" | JSON_INVOCATIONS_FAILED="$invocations_failed" python3 -c '
import json, os, sys
rows = []
for line in sys.stdin.read().splitlines():
    if not line.strip():
        continue
    skill, section, expect, hits, runs, verdict = line.split("\t")
    rows.append({"skill": skill, "split": section, "should_trigger": expect == "yes",
                 "hits": int(hits), "runs": int(runs), "rate": round(int(hits)/int(runs), 3),
                 "verdict": verdict})
# A failed invocation is scored as 0 hits, which looks like a genuine MISS. Machine consumers need
# the signal too, not only the human-readable branch.
print(json.dumps({"results": rows,
                  "invocations_failed": int(os.environ.get("JSON_INVOCATIONS_FAILED", "0"))}, indent=2))
'
  fi
else
  echo
  printf '%-18s %-11s %-8s %-7s %s\n' SKILL SPLIT EXPECT RATE VERDICT
  for row in "${RESULT_ROWS[@]}"; do
    IFS=$'\t' read -r skill section expect hits runs verdict <<<"$row"
    printf '%-18s %-11s %-8s %-7s %s\n' \
      "$skill" "$section" "$expect" "$hits/$runs" "$verdict"
  done
  echo
  if (( invocations_failed > 0 )); then
    echo "run-skill-evals: WARNING — $invocations_failed invocation(s) exited non-zero;" \
         "their queries scored 0 hits. Fix the CLI before trusting a MISS."
    overall_fail=1
  fi
  if (( overall_fail )); then
    echo "run-skill-evals: at least one query missed its threshold"
  else
    echo "run-skill-evals: all queries met the threshold"
  fi
fi

exit $(( overall_fail > 0 ? 1 : 0 ))
