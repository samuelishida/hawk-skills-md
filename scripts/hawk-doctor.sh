#!/usr/bin/env bash
# hawk-doctor — check that a hawk-skills install is intact and not stale.
#
# Why this exists: the portable install (.agents/skills, for Codex/Cursor/Copilot/Gemini CLI/
# OpenCode/Pi) and the Claude Code copy (~/.claude/skills, which is the only path Claude Code
# reads) are two derived copies of one source. Nothing in either harness detects the copies
# drifting apart, and a stale skill silently keeps firing wrong instructions. This script
# compares all three and flags age.
#
# Usage:
#   scripts/hawk-doctor.sh                 # check the default install locations
#   scripts/hawk-doctor.sh --json          # machine-readable
#   scripts/hawk-doctor.sh --claude-dir <p> --agents-dir <p> --source <repo>
#
# Exit codes: 0 = healthy, 1 = problems found, 2 = usage error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

CLAUDE_DIR="$HOME/.claude/skills"
AGENTS_DIR="${HAWK_AGENTS_DIR:-$HOME/.agents/skills}"
STALE_DAYS=90
JSON=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --claude-dir) [[ $# -lt 2 ]] && { echo "hawk-doctor: --claude-dir needs a value" >&2; exit 2; }
                  CLAUDE_DIR="${2/#\~/$HOME}"; shift 2 ;;
    --agents-dir) [[ $# -lt 2 ]] && { echo "hawk-doctor: --agents-dir needs a value" >&2; exit 2; }
                  AGENTS_DIR="${2/#\~/$HOME}"; shift 2 ;;
    --source)     [[ $# -lt 2 ]] && { echo "hawk-doctor: --source needs a value" >&2; exit 2; }
                  SOURCE_ROOT="${2/#\~/$HOME}"; shift 2 ;;
    --stale-days) [[ $# -lt 2 ]] && { echo "hawk-doctor: --stale-days needs a value" >&2; exit 2; }
                  # Validated: the value is used in `(( age_days > STALE_DAYS ))`, where a non-numeric
                  # token is re-evaluated as a variable name — aborts under `set -u`, or silently
                  # evaluates false so the staleness policy is ignored.
                  if ! [[ "$2" =~ ^[0-9]+$ ]]; then
                    echo "hawk-doctor: --stale-days must be a non-negative integer (got '$2')" >&2
                    exit 2
                  fi
                  STALE_DAYS="$2"; shift 2 ;;
    --json)       JSON=1; shift ;;
    -h|--help)    sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "hawk-doctor: unknown argument: $1" >&2; exit 2 ;;
  esac
done

# normalised_sha <SKILL.md> → sha256 with the frontmatter `name:` value replaced by a constant,
# so a `--prefix` install (which rewrites `name:`) is not mistaken for source drift.
# Exits 3 when NO hashing tool exists. It used to return an empty string in that case, which made
# every comparison `"" == ""` succeed — the doctor reported "in sync" for copies it never hashed.
normalised_sha() {
  awk '/^---[[:space:]]*$/ {f++; print; next} f==1 && !d && /^name:/ {print "name: X"; d=1; next} {print}' "$1" 2>/dev/null | {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then openssl dgst -sha256 | awk '{print $NF}'
    else exit 3
    fi
  }
}

# declared_name <SKILL.md> → the frontmatter `name:` value
declared_name() {
  awk '
    /^---[[:space:]]*$/ { fence++; if (fence == 2) exit; next }
    fence == 1 && /^name:/ { sub(/^name:[[:space:]]*/, ""); gsub(/[[:space:]\r]+$/, ""); print; exit }
  ' "$1"
}

problems=0
json_rows=()

emit() { # emit <level> <subject> <message>
  local level="$1" subject="$2" message="$3"
  [[ "$level" != "ok" ]] && problems=$((problems + 1))
  if (( JSON )); then
    # Escape backslash, then quote, then control characters: a message can carry a multi-line
    # traceback and a subject can carry a directory name, so this must produce valid JSON for any
    # input, otherwise --json is unparseable exactly when something is wrong.
    local esc="${message//\\/\\\\}"
    esc="${esc//\"/\\\"}"
    esc="${esc//$'\n'/\\n}"
    esc="${esc//$'\r'/\\r}"
    esc="${esc//$'\t'/\\t}"
    local subj="${subject//\\/\\\\}"
    subj="${subj//\"/\\\"}"
    json_rows+=("$(printf '{"level":"%s","subject":"%s","message":"%s"}' \
      "$level" "$subj" "$esc")")
  else
    case "$level" in
      ok)   printf '  %s✓%s %-28s %s\n' "$(printf '\033[32m')" "$(printf '\033[0m')" "$subject" "$message" ;;
      warn) printf '  %s!%s %-28s %s\n' "$(printf '\033[33m')" "$(printf '\033[0m')" "$subject" "$message" ;;
      fail) printf '  %s✗%s %-28s %s\n' "$(printf '\033[31m')" "$(printf '\033[0m')" "$subject" "$message" ;;
    esac
  fi
}

manifest="$AGENTS_DIR/.hawk-manifest"
[[ "$SOURCE_ROOT" != /* ]] && SOURCE_ROOT="$(cd "$SOURCE_ROOT" && pwd)"

# Preflight: without a sha256 tool every ownership and drift comparison is meaningless, so say so once
# instead of degrading to empty hashes that compare equal.
if ! { command -v sha256sum || command -v shasum || command -v openssl; } >/dev/null 2>&1; then
  echo "hawk-doctor: no sha256 tool found (need sha256sum, shasum, or openssl)" >&2
  exit 2
fi

if (( ! JSON )); then
  echo "hawk-doctor"
  echo "  source      $SOURCE_ROOT"
  echo "  claude dir  $CLAUDE_DIR"
  echo "  agents dir  $AGENTS_DIR"
  echo
fi

# ─── 1. manifest integrity ─────────────────────────────────────────────────────

if [[ ! -f "$manifest" ]]; then
  # One actionable message, not one warning per installed skill. A user who never ran --portable has
  # no manifest, and the untracked scan below would otherwise report all 17 as unexplained.
  emit warn "manifest" "not found at $manifest — portable install was never run (install.sh --portable); skipping drift checks"
  manifest_absent=1
else
  manifest_absent=0
  manifest_prefix=""
  while IFS=$'\t' read -r name m_hash m_src; do
    [[ -n "$name" ]] || continue
    if [[ "$name" == \#* ]]; then
      # Header, e.g. "# hawk-manifest v1 prefix=hawk-". A non-empty prefix means installed
      # bodies were rewritten (agent-name references), so source byte-comparison is expected
      # to differ and is skipped below.
      # Guard the parse: a header WITHOUT `prefix=` (an older or hand-edited format) must not be
      # mistaken for a prefix, or `${name##*prefix=}` returns the whole header and every
      # source-drift warning is silently swallowed.
      if [[ "$name" == *"prefix="* ]]; then
        manifest_prefix="${name##*prefix=}"
      else
        manifest_prefix=""
      fi
      continue
    fi
    c_copy="$CLAUDE_DIR/$name/SKILL.md"
    a_copy="$AGENTS_DIR/$name/SKILL.md"
    # `m_src` is read from a manifest that lives in a directory other harnesses can write to, so it is
    # treated as untrusted: absolute paths only, and only used for existence + hashing (never
    # executed, never read for content). `-` means "no local source" (a remote curl|bash install,
    # whose temp checkout is deleted at exit) — that is not an error.
    src_available=0
    if [[ "$m_src" == "-" ]]; then
      : # remote install: nothing to compare against
    elif [[ -z "$m_src" || "$m_src" != /* ]]; then
      emit warn "$name" "manifest entry has an unusable source path ('$m_src'); expected an absolute path"
    else
      src_available=1
      s_copy="$m_src/SKILL.md"
      if [[ ! -f "$s_copy" && -n "$SOURCE_ROOT" && -d "$SOURCE_ROOT/skills/$name" ]]; then
        # --source points at a different checkout: prefer it over a stale recorded path.
        s_copy="$SOURCE_ROOT/skills/$name/SKILL.md"
      fi
      [[ -f "$s_copy" ]] || { emit fail "$name" "source missing: $s_copy"; src_available=0; }
    fi

    if (( src_available )); then
      src_hash="$(normalised_sha "$s_copy")"
      if [[ "$src_hash" != "$m_hash" && -z "$manifest_prefix" ]]; then
        emit warn "$name" "installed from an older source revision (source changed since install)"
      fi
    fi
    [[ -f "$c_copy" ]] || { emit fail "$name" "missing Claude Code copy: $c_copy"; continue; }
    [[ -f "$a_copy" ]] || { emit fail "$name" "missing portable copy: $a_copy"; continue; }

    c_hash="$(normalised_sha "$c_copy")"; a_hash="$(normalised_sha "$a_copy")"
    if [[ "$c_hash" != "$a_hash" ]]; then
      emit fail "$name" "DRIFT: ~/.claude and .agents copies differ (claude=${c_hash:0:12} agents=${a_hash:0:12})"
      continue
    fi
    # Declared names must also agree, so a renamed copy is caught even when the bodies match.
    c_name="$(declared_name "$c_copy")"; a_name="$(declared_name "$a_copy")"
    if [[ -n "$c_name" && -n "$a_name" && "$c_name" != "$a_name" ]]; then
      emit fail "$name" "DRIFT: declared name differs (claude='$c_name' agents='$a_name')"
      continue
    fi
    if [[ "$m_hash" != "$c_hash" ]]; then
      emit warn "$name" "installed copy differs from the revision recorded in the manifest (hand-edited?)"
    else
      emit ok "$name" "in sync (claude == agents == manifest)"
    fi
  done <"$manifest"
fi

# ─── 2. untracked installs ─────────────────────────────────────────────────────

known_skills=()
if [[ -d "$SOURCE_ROOT/skills" ]]; then
  for src in "$SOURCE_ROOT"/skills/*/; do
    [[ -f "$src/SKILL.md" ]] || continue
    known_skills+=("$(basename "$src")")
  done
fi

in_manifest() { # in_manifest <installed-dir-name>
  [[ -f "$manifest" ]] || return 1
  awk -F'\t' -v n="$1" '$1==n{found=1} END{exit !found}' "$manifest"
}

if [[ -d "$CLAUDE_DIR" ]] && (( ${#known_skills[@]} > 0 )) && (( ! manifest_absent )); then
  # Both roots are scanned: a stale copy can exist in the portable root with no Claude-side twin, and
  # the portable root is the one other harnesses read.
  for scan_root in "$CLAUDE_DIR" "$AGENTS_DIR"; do
    [[ -d "$scan_root" ]] || continue
  for d in "$scan_root"/*/; do
    [[ -d "$d" ]] || continue
    [[ -f "$d/SKILL.md" ]] || continue
    base="$(basename "$d")"
    # Only consider directories whose declared name matches a skill we ship.
    declared="$(awk '
      /^---[[:space:]]*$/ { fence++; if (fence == 2) exit; next }
      fence == 1 && /^name:/ { sub(/^name:[[:space:]]*/, ""); gsub(/[[:space:]\r]+$/, ""); print; exit }
    ' "$d/SKILL.md")"
    is_ours=0
    for k in "${known_skills[@]}"; do
      # Suffix match, matching install.sh/uninstall.sh: `my-cap` is a candidate for `cap`, but
      # `notes-on-code-audit` is not ours merely because it contains the name.
      [[ -n "$declared" && "$declared" == *"$k" ]] && is_ours=1
    done
    (( is_ours )) || continue
    in_manifest "$base" && continue
    emit warn "untracked:$base" "installed but absent from the manifest (pre-dates --portable?)"
  done
  done
fi

# ─── 2b. agent profiles ───────────────────────────────────────────────────────

# The skills are compared against the manifest, but nothing ever looked at the agent directory:
# `install.sh --prefix hawk-` writes `hawk-audit-logic.md` NEXT TO `audit-logic.md`, and neither this
# script nor the linter reported the duplicate. Only the Claude Code agents directory is scanned —
# profiles are never mirrored, so a hand-made copy elsewhere is out of scope by design.
AGENTS_TARGET="$(dirname "$CLAUDE_DIR")/agents"
if [[ -d "$AGENTS_TARGET" && -d "$SOURCE_ROOT/agents" ]]; then
  shipped_agents=()
  for src in "$SOURCE_ROOT"/agents/*.md; do
    [[ -f "$src" ]] || continue
    shipped_agents+=("$(basename "$src" .md)")
  done
  for f in "$AGENTS_TARGET"/*.md; do
    [[ -f "$f" ]] || continue
    base="$(basename "$f" .md)"
    exact=0
    for k in "${shipped_agents[@]}"; do
      [[ "$base" == "$k" ]] && exact=1
    done
    # A profile we ship under its own name is fine; anything else has to justify itself.
    (( exact )) && continue
    declared="$(declared_name "$f")"
    for k in "${shipped_agents[@]}"; do
      if [[ "$declared" == *"$k" || "$base" == *"$k" ]]; then
        # The sibling test is what separates a duplicate from a prefixed install. `--prefix hawk-`
        # produces `hawk-audit-logic.md` and NO `audit-logic.md` — normal, and it must stay silent.
        # A duplicate is a second copy sitting BESIDE the profile we already ship under its own name.
        [[ -f "$AGENTS_TARGET/$k.md" ]] || continue
        emit warn "stray-agent:$base" "declares itself '${declared:-$base}', a second copy of '$k' which is already installed under its own name (a --prefix run leaves these behind); delete it unless you meant to install it twice"
        break
      fi
    done
  done
fi

# ─── 3. staleness ──────────────────────────────────────────────────────────────

# Used to read `metadata.last-reviewed` from each SKILL.md. That field is gone: the claude.ai /
# Skills API packaging path rejects frontmatter it does not know, so the date lives in git instead —
# which also cannot be forgotten or hand-edited to look fresh.
if [[ -d "$SOURCE_ROOT/skills" ]]; then
  today="$(date +%s)"
  have_git=0
  if command -v git >/dev/null 2>&1 && git -C "$SOURCE_ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    have_git=1
  else
    emit warn "staleness" "not a git checkout — staleness cannot be determined (skipping)"
  fi
  if (( have_git )); then
    for src in "$SOURCE_ROOT"/skills/*/SKILL.md; do
      [[ -f "$src" ]] || continue
      skill="$(basename "$(dirname "$src")")"
      # Last commit that touched this skill, as YYYY-MM-DD. Untracked or never-committed files have
      # no date; that is reported rather than silently treated as fresh.
      reviewed="$(git -C "$SOURCE_ROOT" log -1 --format=%cs -- "skills/$skill/SKILL.md" 2>/dev/null)"
      if [[ -z "$reviewed" ]]; then
        emit warn "$skill" "no commit history for this skill — staleness is unknown"
        continue
      fi
      if ! reviewed_epoch="$(date -d "$reviewed" +%s 2>/dev/null || date -j -f "%Y-%m-%d" "$reviewed" +%s 2>/dev/null)"; then
        emit warn "$skill" "git gave an unparseable date '$reviewed'"
        continue
      fi
      age_days=$(( (today - reviewed_epoch) / 86400 ))
      if (( age_days > STALE_DAYS )); then
        emit warn "$skill" "not touched in ${age_days} days (> ${STALE_DAYS}) — skills rot like docs"
      fi
    done
  fi
fi

# ─── 4. spec lint ──────────────────────────────────────────────────────────────

if [[ -x "$SCRIPT_DIR/skill-lint.py" ]] || [[ -f "$SCRIPT_DIR/skill-lint.py" ]]; then
  if out="$(python3 "$SCRIPT_DIR/skill-lint.py" --quiet 2>&1)"; then
    emit ok "skill-lint" "no errors"
  else
    emit fail "skill-lint" "${out:-lint reported errors}"
  fi
fi

if (( JSON )); then
  # Count guard: `${arr[*]}` on an empty array is an unbound-variable error under `set -u` on
  # bash 3.2 (macOS /bin/bash).
  if (( ${#json_rows[@]} == 0 )); then
    printf '[]\n'
  else
    printf '[%s]\n' "$(IFS=,; echo "${json_rows[*]}")"
  fi
else
  echo
  if (( problems == 0 )); then
    echo "hawk-doctor: healthy"
  else
    echo "hawk-doctor: $problems problem(s) found"
  fi
fi

exit $(( problems > 0 ? 1 : 0 ))
