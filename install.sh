#!/usr/bin/env bash
# hawk-skills — opinionated Claude Code skills
# https://gitlab.com/samuelishida/hawk-skills-md
#
# Quick install (no clone required):
#   curl -fsSL https://gitlab.com/samuelishida/hawk-skills-md/-/raw/main/install.sh | bash
#
# With flags:
#   curl -fsSL .../install.sh | bash -s -- --select         # interactive picker
#   curl -fsSL .../install.sh | bash -s -- --dry-run
#   curl -fsSL .../install.sh | bash -s -- --only code-audit
#   curl -fsSL .../install.sh | bash -s -- --prefix hawk-   # namespace all skills
#   curl -fsSL .../install.sh | bash -s -- --statusline     # also install statusline
#   curl -fsSL .../install.sh | bash -s -- --no-statusline  # skip statusline prompt
#
# From a cloned checkout:
#   ./install.sh

set -euo pipefail

REPO="samuelishida/hawk-skills-md"
BRANCH="main"
TARBALL_URL="https://gitlab.com/${REPO}/-/archive/${BRANCH}/${REPO}-${BRANCH}.tar.gz"

# ─── colors ────────────────────────────────────────────────────────────────────

if [[ -t 1 ]] && [[ -z "${NO_COLOR:-}" ]]; then
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  RED=$'\033[31m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  BLUE=$'\033[34m'
  MAG=$'\033[35m'
  CYAN=$'\033[36m'
  GREY=$'\033[90m'
  RESET=$'\033[0m'
  HIDE_CURSOR=$'\033[?25l'
  SHOW_CURSOR=$'\033[?25h'
else
  BOLD=""; DIM=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; MAG=""; CYAN=""; GREY=""; RESET=""
  HIDE_CURSOR=""; SHOW_CURSOR=""
fi

# ─── primitives ────────────────────────────────────────────────────────────────

step() { printf '%s→%s %s\n'   "${BLUE}"  "${RESET}" "$1"; }
ok()   { printf '%s✓%s %s\n'   "${GREEN}" "${RESET}" "$1"; }
warn() { printf '%s!%s %s\n'   "${YELLOW}" "${RESET}" "$1"; }
fail() { printf '%s✗%s %s\n'   "${RED}"   "${RESET}" "$1" >&2; }
sub()  { printf '   %s%s%s\n'  "${DIM}"   "$1" "${RESET}"; }
hr()   { printf '%s──────────────────────────────────────────────────%s\n' "${DIM}" "${RESET}"; }

banner() {
  printf '\n'
  printf '%s' "${CYAN}"
  cat <<'EOF'
   _                    _          _    _ _ _
  | |                  | |        | |  (_) | |
  | |__   __ ___      _| | __  ___| | ___| | |___
  | '_ \ / _` \ \ /\ / / |/ / / __| |/ / | | / __|
  | | | | (_| |\ V  V /|   <  \__ \   <| | | \__ \
  |_| |_|\__,_| \_/\_/ |_|\_\ |___/_|\_\_|_|_|___/
EOF
  printf '%s\n' "${RESET}"
  printf '   %sblind • parallel • independent%s\n'    "${DIM}" "${RESET}"
  printf '   %sopinionated Claude Code skills%s\n\n'  "${DIM}" "${RESET}"
}

# spinner: spinner <pid> <message>
spinner() {
  local pid=$1
  local msg=$2
  local frames='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
  local i=0
  printf '%s' "${HIDE_CURSOR}"
  while kill -0 "$pid" 2>/dev/null; do
    local frame="${frames:$((i % ${#frames})):1}"
    printf '\r\033[K  %s%s%s %s' "${CYAN}" "$frame" "${RESET}" "$msg"
    i=$((i + 1))
    sleep 0.08
  done
  printf '\r\033[K'
  printf '%s' "${SHOW_CURSOR}"
}

# boxed: print a 2-column box around the given lines
boxed() {
  local lines=("$@")
  local maxlen=0
  local strip
  for line in "${lines[@]}"; do
    # strip ANSI for length calc
    strip="$(printf '%s' "$line" | sed -E $'s/\033\\[[0-9;?]*[a-zA-Z]//g')"
    (( ${#strip} > maxlen )) && maxlen=${#strip}
  done
  local width=$((maxlen + 4))
  local border
  border="$(printf '─%.0s' $(seq 1 $width))"
  printf '%s╭%s╮%s\n' "${DIM}" "$border" "${RESET}"
  for line in "${lines[@]}"; do
    strip="$(printf '%s' "$line" | sed -E $'s/\033\\[[0-9;?]*[a-zA-Z]//g')"
    local pad=$((maxlen - ${#strip}))
    printf '%s│%s  %s%*s  %s│%s\n' "${DIM}" "${RESET}" "$line" "$pad" "" "${DIM}" "${RESET}"
  done
  printf '%s╰%s╯%s\n' "${DIM}" "$border" "${RESET}"
}

# cleanup on any exit
TMPDIR_CLEANUP=""
TMP_FILES_CLEANUP=()   # individual temp files to remove (e.g. a manifest under construction)
cleanup() {
  printf '%s' "${SHOW_CURSOR}"
  if [[ -n "$TMPDIR_CLEANUP" && -d "$TMPDIR_CLEANUP" ]]; then
    rm -rf "$TMPDIR_CLEANUP"
  fi
  if (( ${#TMP_FILES_CLEANUP[@]} > 0 )); then
    for f in "${TMP_FILES_CLEANUP[@]}"; do
      [[ -n "$f" ]] && rm -f "$f"
    done
  fi
}
trap cleanup EXIT INT TERM

# ─── arg parsing ───────────────────────────────────────────────────────────────

dry_run=0
only_list=()
prefix=""
prefix_set=0           # 1 = user supplied --prefix (skip interactive prompt)
statusline_choice=""   # "" = ask interactively, "yes" / "no" otherwise
select_forced=0        # --select: documented in the README; the picker is already the default
with_evals=0           # 0 = do not ship the dev-only evals/ tree into the install
agents_dir=""         # portable install target; empty = off
adopt=0                # --adopt: allow a pre-manifest mirror dir after proving ownership per entry

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry_run=1; shift ;;
    --only)
      if [[ $# -lt 2 ]]; then fail "--only requires a skill name"; exit 2; fi
      only_list+=("$2")
      shift 2
      ;;
    --statusline)    statusline_choice="yes"; shift ;;
    --no-statusline) statusline_choice="no";  shift ;;
    --select)        select_forced=1; shift ;;
    --with-evals)    with_evals=1; shift ;;
    --no-evals)      with_evals=0; shift ;;
    --agents-dir)
      if [[ $# -lt 2 ]]; then fail "--agents-dir requires a value"; exit 2; fi
      case "$2" in
        --*) fail "--agents-dir value cannot start with -- (got '$2')"; exit 2 ;;
      esac
      agents_dir="${2/#\~/$HOME}"
      shift 2
      ;;
    --portable)
      agents_dir="${HAWK_AGENTS_DIR:-$HOME/.agents/skills}"
      shift
      ;;
    --no-portable) agents_dir=""; shift ;;
    --adopt) adopt=1; shift ;;
    --prefix)
      if [[ $# -lt 2 ]]; then fail "--prefix requires a value (use --prefix '' for none)"; exit 2; fi
      case "$2" in
        --*) fail "--prefix value cannot start with -- (got '$2'; use --prefix '' for none)"; exit 2 ;;
      esac
      # Block characters that would break sed regex/replacement, filenames,
      # or shell quoting. Allows letters, digits, _, -, :, . — covers the
      # common namespace styles (`hawk-`, `h:`, `my.org.`).
      if [[ -n "$2" && ! "$2" =~ ^[a-zA-Z0-9_:.\-]+$ ]]; then
        fail "--prefix may only contain letters, digits, '_', '-', ':', '.' (got '$2')"
        exit 2
      fi
      prefix="$2"
      prefix_set=1
      shift 2
      ;;
    -h|--help)
      banner
      cat <<EOF
${BOLD}Usage${RESET}
  ./install.sh                       interactive: pick a prefix, then choose skills
  ./install.sh --dry-run             show plan, do not install
  ./install.sh --only <name>         install one skill, no prompts (repeatable)
  ./install.sh --select              run the interactive picker (this is also the default)
  ./install.sh --with-evals          also install each skill's evals/ tree (dev data, off by default)
  ./install.sh --prefix <p>          namespace skills + agents (e.g. hawk-, h:)
                                     allowed: letters/digits/_/-/:/. or '' for none
  ./install.sh --statusline          also install the hawk statusline
  ./install.sh --no-statusline       skip the statusline prompt
  ./install.sh --portable            also install to ~/.agents/skills (cross-tool path)
                                     (override with HAWK_AGENTS_DIR or --agents-dir <p>)
  ./install.sh --agents-dir <p>      portable install target (implies --portable)
  ./install.sh --no-portable         skip the portable install
  ./install.sh --adopt               write into a portable dir that has no .hawk-manifest,
                                     after proving each entry we are about to replace is ours
                                     (for mirrors made before the manifest existed)

${BOLD}Remote (no clone required)${RESET}
  curl -fsSL https://gitlab.com/${REPO}/-/raw/main/install.sh | bash

EOF
      exit 0
      ;;
    *) fail "unknown argument: $1"; exit 2 ;;
  esac
done

# ─── locate source ─────────────────────────────────────────────────────────────

# When piped from curl, BASH_SOURCE is empty / non-file. When run as a script,
# the sibling skills/ dir tells us this is a local checkout.
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" ]] \
  && [[ "${BASH_SOURCE[0]}" != "bash" ]] \
  && [[ "${BASH_SOURCE[0]}" != "/dev/stdin" ]] \
  && [[ -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

banner

if [[ -n "$SCRIPT_DIR" && -d "$SCRIPT_DIR/skills" ]]; then
  SOURCE_DIR="$SCRIPT_DIR/skills"
  REPO_ROOT="$SCRIPT_DIR"
  sub "source: local checkout"
else
  if ! command -v curl >/dev/null 2>&1; then fail "curl is required";  exit 1; fi
  if ! command -v tar  >/dev/null 2>&1; then fail "tar is required";   exit 1; fi
  TMPDIR_CLEANUP="$(mktemp -d -t hawk-skills.XXXXXX)"
  curl -fsSL "$TARBALL_URL" -o "$TMPDIR_CLEANUP/repo.tar.gz" &
  curl_pid=$!
  spinner "$curl_pid" "Fetching from gitlab.com/${REPO}@${BRANCH}…"
  if ! wait "$curl_pid"; then
    fail "could not download $TARBALL_URL"
    exit 1
  fi
  ok "Downloaded"
  tar -xzf "$TMPDIR_CLEANUP/repo.tar.gz" -C "$TMPDIR_CLEANUP"
  extracted="$(find "$TMPDIR_CLEANUP" -maxdepth 1 -type d -name "hawk-skills-*" | head -n 1)"
  if [[ -z "$extracted" || ! -d "$extracted/skills" ]]; then
    fail "could not locate skills/ in downloaded tarball"; exit 1
  fi
  SOURCE_DIR="$extracted/skills"
  REPO_ROOT="$extracted"
fi

STATUSLINE_SRC="$REPO_ROOT/statusline/statusline.sh"
AGENTS_SRC="$REPO_ROOT/agents"

# normalised_sha <SKILL.md> → sha256 with the frontmatter `name:` value replaced by a constant,
# so a --prefix rewrite does not look like source drift while body/description edits still do.
# Exits 3 when no hashing tool exists, rather than returning an empty hash.
normalised_sha() {
  local f="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    awk '/^---[[:space:]]*$/ {f++; print; next} f==1 && !d && /^name:/ {print "name: X"; d=1; next} {print}' "$f" | sha256sum | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    awk '/^---[[:space:]]*$/ {f++; print; next} f==1 && !d && /^name:/ {print "name: X"; d=1; next} {print}' "$f" | shasum -a 256 | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    awk '/^---[[:space:]]*$/ {f++; print; next} f==1 && !d && /^name:/ {print "name: X"; d=1; next} {print}' "$f" | openssl dgst -sha256 | awk '{print $NF}'
  else
    return 3
  fi
}

# ─── verify target ─────────────────────────────────────────────────────────────

TARGET_DIR="$HOME/.claude/skills"

if [[ ! -d "$HOME/.claude" ]]; then
  fail "$HOME/.claude does not exist — is Claude Code installed?"
  sub "see https://docs.claude.com/claude-code"
  exit 1
fi

mkdir -p "$TARGET_DIR"

# ─── enumerate skills + descriptions ───────────────────────────────────────────

skills=()
descriptions=()
# read_description <skill_dir> → echoes the description: line from SKILL.md
# Trailing whitespace and CR are trimmed so editors that introduce them
# don't break the description-match safety net used by uninstall.
read_description() {
  local md="$1/SKILL.md"
  [[ -f "$md" ]] || { printf ''; return; }
  awk '
    /^---[[:space:]]*$/ { fence++; if (fence == 2) exit; next }
    fence == 1 && /^description:/ {
      sub(/^description:[[:space:]]*/, "")
      sub(/[[:space:]\r]+$/, "")
      print
      exit
    }
  ' "$md"
}

# declared_matches <SKILL.md path> <expected installed name> → true when the frontmatter `name:` field
# ends with the expected name. Fence-gated, matching every other ownership decision in this repo, and
# used only by --adopt: it is what lets a pre-manifest mirror be written to without weakening the
# "do not write into a directory we do not own" rule for anyone who does not pass the flag.
declared_matches() {
  local md="$1" expected="$2" declared
  declared="$(awk '
    /^---[[:space:]]*$/ { fence++; if (fence == 2) exit; next }
    fence == 1 && /^name:/ {
      sub(/^name:[[:space:]]*/, "")
      sub(/[[:space:]\r]+$/, "")
      print
      exit
    }
  ' "$md")"
  [[ -n "$declared" && "$declared" == *"$expected" ]]
}

for src in "$SOURCE_DIR"/*/; do
  name="$(basename "$src")"
  # Skip non-skill directories (shared fragments, support files).
  # Convention: prefix with `_` to opt out of the picker. They still
  # ship with the install (copied below) so skills can reference them.
  [[ "$name" == _* ]] && continue
  [[ -f "$src/SKILL.md" ]] || continue
  skills+=("$name")
  descriptions+=("$(read_description "$src")")
done

if [[ ${#skills[@]} -eq 0 ]]; then
  fail "no skills found in $SOURCE_DIR"
  exit 1
fi

# ─── tty detection ─────────────────────────────────────────────────────────────

tty_in=""
if [[ -e /dev/tty ]] && [[ -r /dev/tty ]] && { exec 3</dev/tty; } 2>/dev/null; then
  tty_in="/dev/tty"
fi

# Interactive flow runs by default when we have a tty AND --only wasn't given.
interactive=1
if [[ -z "$tty_in" ]] || [[ ${#only_list[@]} -gt 0 ]]; then
  interactive=0
fi

# ─── prompt for prefix ─────────────────────────────────────────────────────────

if (( interactive )) && ! (( prefix_set )); then
  printf '\n'
  printf '   %sNamespace prefix?%s %s(optional — press enter for none)%s\n' \
    "${BOLD}" "${RESET}" "${DIM}" "${RESET}"
  printf '   %slets these skills coexist with same-named project skills%s\n' \
    "${DIM}" "${RESET}"
  printf '   %sex: prefix %shawk-%s installs %scap%s as %shawk-cap%s\n' \
    "${DIM}" "${BOLD}" "${RESET}${DIM}" "${BOLD}" "${RESET}${DIM}" "${BOLD}" "${RESET}"
  printf '\n   %sprefix>%s ' "${CYAN}" "${RESET}"
  IFS= read -r prefix <"$tty_in" || prefix=""
  prefix="${prefix#"${prefix%%[![:space:]]*}"}"   # ltrim
  prefix="${prefix%"${prefix##*[![:space:]]}"}"   # rtrim
  if [[ -n "$prefix" && ! "$prefix" =~ ^[a-zA-Z0-9_:.\-]+$ ]]; then
    fail "prefix may only contain letters, digits, '_', '-', ':', '.' (got '$prefix')"
    exit 2
  fi
  printf '\n'
fi

# ─── interactive checkbox picker ───────────────────────────────────────────────

if (( interactive )); then
  # selected[i] = 1 if checked. default: all selected.
  selected=()
  for _ in "${skills[@]}"; do selected+=(1); done
  cursor=0

  # Detect terminal width for word-wrapping the description block.
  term_cols="${COLUMNS:-0}"
  if (( term_cols == 0 )) && command -v tput >/dev/null 2>&1; then
    term_cols="$(tput cols </dev/tty 2>/dev/null || echo 0)"
  fi
  (( term_cols == 0 )) && term_cols=100
  wrap_width=$(( term_cols - 6 ))
  (( wrap_width < 30 )) && wrap_width=30

  drawn_rows=0   # rows the previous draw printed; used to redraw cleanly

  draw() {
    local rows=0
    printf '   %sChoose which skills to install%s  %s↑/↓ move · space toggle · a all · n none · enter confirm · q quit%s\n' \
      "${BOLD}" "${RESET}" "${DIM}" "${RESET}"
    rows=$((rows + 1))
    hr; rows=$((rows + 1))

    local i=0
    local box pointer
    for name in "${skills[@]}"; do
      if (( selected[i] )); then box="${GREEN}[✓]${RESET}"; else box="${DIM}[ ]${RESET}"; fi
      if (( i == cursor )); then pointer="${CYAN}❯${RESET}"; else pointer=" "; fi
      printf '   %s %s %s\n' "$pointer" "$box" "$name"
      rows=$((rows + 1))
      i=$((i + 1))
    done
    hr; rows=$((rows + 1))

    # Full description for the highlighted skill, soft-wrapped on word boundaries.
    local desc="${descriptions[cursor]}"
    if [[ -n "$desc" ]]; then
      local line
      while IFS= read -r line; do
        printf '   %s%s%s\n' "${DIM}" "$line" "${RESET}"
        rows=$((rows + 1))
      done < <(printf '%s\n' "$desc" | fold -s -w "$wrap_width")
    else
      printf '   %s(no description)%s\n' "${DIM}" "${RESET}"
      rows=$((rows + 1))
    fi

    drawn_rows=$rows
  }

  # Bash 3.2 (macOS default) only accepts integer timeouts for `read -t`.
  # Bash 4+ accepts fractional. Pick the smallest value supported.
  if (( ${BASH_VERSINFO[0]:-3} >= 4 )); then
    esc_timeout="0.05"
  else
    esc_timeout="1"
  fi

  read_key() {
    local k
    IFS= read -rsn1 k <"$tty_in"
    if [[ "$k" == $'\033' ]]; then
      local rest=""
      IFS= read -rsn2 -t "$esc_timeout" rest <"$tty_in" || rest=""
      k="$k$rest"
    fi
    printf '%s' "$k"
  }

  printf '%s' "${HIDE_CURSOR}"
  draw
  while true; do
    key="$(read_key)"
    case "$key" in
      $'\033[A'|k) (( cursor > 0 )) && cursor=$((cursor - 1)) ;;
      $'\033[B'|j) (( cursor < ${#skills[@]} - 1 )) && cursor=$((cursor + 1)) ;;
      ' ')         selected[cursor]=$(( 1 - selected[cursor] )) ;;
      a|A)         for i in "${!selected[@]}"; do selected[i]=1; done ;;
      n|N)         for i in "${!selected[@]}"; do selected[i]=0; done ;;
      ''|$'\n'|$'\r') break ;;
      q|Q)         printf '%s' "${SHOW_CURSOR}"; warn "aborted"; exit 130 ;;
    esac
    # Move cursor up by the rows the previous draw printed, clear to end of
    # screen, redraw. drawn_rows is updated by draw() each call so the count
    # tracks variable-height description blocks.
    printf '\033[%dA\033[J' "$drawn_rows"
    draw
  done
  printf '%s' "${SHOW_CURSOR}"

  only_list=()
  for i in "${!skills[@]}"; do
    (( selected[i] )) && only_list+=("${skills[i]}")
  done
  if [[ ${#only_list[@]} -eq 0 ]]; then
    warn "no skills selected — exiting"
    exit 0
  fi
fi

# ─── prompt for statusline ─────────────────────────────────────────────────────

if (( interactive )) && [[ -z "$statusline_choice" ]] && [[ -f "$STATUSLINE_SRC" ]]; then
  printf '\n'
  printf '   %sInstall the hawk statusline?%s %s(project · branch · context %%)%s\n' \
    "${BOLD}" "${RESET}" "${DIM}" "${RESET}"
  printf '   %swrites ~/.claude/hawk-statusline.sh and updates ~/.claude/settings.json%s\n' \
    "${DIM}" "${RESET}"
  printf '\n   %sinstall? [y/N]>%s ' "${CYAN}" "${RESET}"
  IFS= read -r reply <"$tty_in" || reply=""
  case "$reply" in
    y|Y|yes|YES) statusline_choice="yes" ;;
    *)           statusline_choice="no"  ;;
  esac
  printf '\n'
fi

# ─── install ───────────────────────────────────────────────────────────────────

should_install() {
  local name="$1"
  if [[ ${#only_list[@]} -eq 0 ]]; then return 0; fi
  for picked in "${only_list[@]}"; do
    [[ "$picked" == "$name" ]] && return 0
  done
  return 1
}

if (( dry_run )); then
  step "Planning installation → ${BOLD}${TARGET_DIR}${RESET}"
else
  step "Installing skills → ${BOLD}${TARGET_DIR}${RESET}"
fi
hr

count=0
fresh=0
replaced=0
installed_skill_dirs=()   # absolute paths of SKILL.md dirs this run wrote
for name in "${skills[@]}"; do
  should_install "$name" || continue
  src="$SOURCE_DIR/$name"
  installed_name="${prefix}${name}"
  dest="$TARGET_DIR/${installed_name}"
  existed=0
  [[ -e "$dest" ]] && existed=1

  display="$installed_name"
  if [[ -n "$prefix" ]]; then
    display="${name} ${DIM}→${RESET} ${BOLD}${installed_name}${RESET}"
  fi

  if (( dry_run )); then
    if (( existed )); then
      printf '   %s↻%s %s %s(would replace)%s\n' "${YELLOW}" "${RESET}" "$display" "${DIM}" "${RESET}"
    else
      printf '   %s+%s %s %s(would install)%s\n' "${GREEN}"  "${RESET}" "$display" "${DIM}" "${RESET}"
    fi
  else
    rm -rf "$dest"
    cp -R "$src" "$dest"
    # evals/ is development data (queries, assertions, baselines), not part of using the skill.
    # It used to ship to every user because `cp -R` copies the whole directory; there was no way to
    # opt out. Now it is opt-in: --with-evals keeps it.
    if (( ! with_evals )) && [[ -d "$dest/evals" ]]; then
      rm -rf "$dest/evals"
    fi
    # Rewrite the SKILL.md `name:` field so the slash-command matches the dir.
    if [[ -n "$prefix" && -f "$dest/SKILL.md" ]]; then
      # Cross-platform sed (-i.bak works on macOS BSD sed and GNU sed).
      sed -i.bak -E "s/^name:[[:space:]]*${name}[[:space:]]*$/name: ${installed_name}/" "$dest/SKILL.md"
      rm -f "$dest/SKILL.md.bak"
    fi
    installed_skill_dirs+=("$dest")
    if (( existed )); then
      printf '   %s↻%s %s %s(replaced)%s\n' "${YELLOW}" "${RESET}" "$display" "${DIM}" "${RESET}"
      replaced=$((replaced + 1))
    else
      printf '   %s✓%s %s\n' "${GREEN}" "${RESET}" "$display"
      fresh=$((fresh + 1))
    fi
  fi
  count=$((count + 1))
done

hr

if [[ ${#only_list[@]} -gt 0 && $count -eq 0 ]]; then
  fail "no skills matched filter: ${only_list[*]}"
  exit 1
fi

# ─── agents ────────────────────────────────────────────────────────────────────
# Subagent definitions live at ~/.claude/agents/<name>.md and are referenced
# by skills via Agent(subagent_type="<name>", …). Always installed alongside
# skills — they're tiny and the audit-using skills depend on them.
# When --prefix is set: rewrite each agent's filename + `name:` field, and
# rewrite all agent-name references inside SKILL.md files this run installed
# so the wiring matches.

AGENTS_TARGET="$HOME/.claude/agents"
agent_names=()

if [[ -d "$AGENTS_SRC" ]]; then
  # Enumerate agent base names. Validate each — `${name}` is interpolated
  # into sed regexes and filenames; lowercase letters/digits/hyphens only.
  for src in "$AGENTS_SRC"/*.md; do
    [[ -f "$src" ]] || continue
    n="$(basename "$src" .md)"
    if [[ ! "$n" =~ ^[a-z0-9-]+$ ]]; then
      fail "agent name '$n' must be lowercase letters/digits/hyphens"
      exit 1
    fi
    agent_names+=("$n")
  done

  if (( ${#agent_names[@]} > 0 )); then
    if (( dry_run )); then
      step "Planning agents → ${BOLD}${AGENTS_TARGET}${RESET}"
      hr
      for name in "${agent_names[@]}"; do
        installed="${prefix}${name}"
        dest="$AGENTS_TARGET/${installed}.md"
        if [[ -e "$dest" ]]; then
          printf '   %s↻%s %s.md %s(would replace)%s\n' "${YELLOW}" "${RESET}" "$installed" "${DIM}" "${RESET}"
        else
          printf '   %s+%s %s.md %s(would install)%s\n' "${GREEN}" "${RESET}" "$installed" "${DIM}" "${RESET}"
        fi
      done
      hr
    else
      mkdir -p "$AGENTS_TARGET"
      step "Installing agents → ${BOLD}${AGENTS_TARGET}${RESET}"
      hr
      for name in "${agent_names[@]}"; do
        src="$AGENTS_SRC/${name}.md"
        installed="${prefix}${name}"
        dest="$AGENTS_TARGET/${installed}.md"
        existed=0
        [[ -e "$dest" ]] && existed=1
        cp "$src" "$dest"
        # Rewrite the agent's `name:` frontmatter field when prefixed.
        if [[ -n "$prefix" ]]; then
          sed -i.bak -E "s/^name:[[:space:]]*${name}[[:space:]]*$/name: ${installed}/" "$dest"
          rm -f "$dest.bak"
        fi
        if (( existed )); then
          printf '   %s↻%s %s.md %s(replaced)%s\n' "${YELLOW}" "${RESET}" "$installed" "${DIM}" "${RESET}"
        else
          printf '   %s✓%s %s.md\n' "${GREEN}" "${RESET}" "$installed"
        fi
      done
      hr

      # Rewrite agent-name references inside SKILL.md files THIS RUN installed.
      # Restricted to installed_skill_dirs so we don't touch unrelated user
      # skills or older hawk installs at a different prefix.
      # One sed pass per file with all agent rewrites combined as -e args.
      if [[ -n "$prefix" ]] && (( ${#installed_skill_dirs[@]} > 0 )); then
        sed_args=()
        for name in "${agent_names[@]}"; do
          # Word-bounded match: requires non-word/non-hyphen on each side so we
          # don't rewrite inside longer names (`audit-logic-extra`) or wildcard
          # references in prose (`audit-*`).
          sed_args+=(-e "s/([^a-zA-Z0-9_-])${name}([^a-zA-Z0-9_-])/\1${prefix}${name}\2/g")
        done
        for md_dir in "${installed_skill_dirs[@]}"; do
          md="$md_dir/SKILL.md"
          [[ -f "$md" ]] || continue
          sed -i.bak -E "${sed_args[@]}" "$md"
          rm -f "$md.bak"
        done
      fi
    fi
  fi
fi

# ─── portable install (cross-tool) ────────────────────────────────────────────
# Claude Code reads only ~/.claude/skills; Codex, Cursor, Copilot/VS Code, Gemini CLI,
# OpenCode and Pi read .agents/skills, and Claude Code does NOT read that path. A
# cross-tool install therefore needs both. The repo stays the single source of truth:
# both destinations are derived copies, and the manifest lets scripts/hawk-doctor.sh
# detect drift between them and the source.
if [[ -n "$agents_dir" ]]; then
  # Guard rails. The mirror writes and `rm -rf`s inside this directory, so ownership must be
  # provable, not assumed. TARGET_DIR is known here, which is why this is not in the flag parser.
  resolved_agents_dir="$(cd "$agents_dir" 2>/dev/null && pwd || printf '%s' "$agents_dir")"
  resolved_home="$(cd "$HOME" 2>/dev/null && pwd || printf '%s' "$HOME")"
  if [[ "$agents_dir" == "/" || "$resolved_agents_dir" == "/" \
     || "$resolved_agents_dir" == "$resolved_home" \
     || "$resolved_agents_dir" == "$(cd "$TARGET_DIR" 2>/dev/null && pwd || printf '%s' "${TARGET_DIR%/}")" ]]; then
    fail "--agents-dir must be a dedicated directory, not /, \$HOME, or the Claude Code skills dir (got '$agents_dir')"
    exit 2
  fi
  if [[ -L "$agents_dir" ]]; then
    fail "--agents-dir is a symlink ($agents_dir); use the real directory so removal cannot follow the link"
    exit 2
  fi
  # The source tree is not a valid destination: `rm -rf <dir>/<skill>` would delete the checkout's own
  # skills/ content and copy the installed variant back over it.
  resolved_source="$(cd "$SOURCE_DIR" 2>/dev/null && pwd || printf '%s' "${SOURCE_DIR%/}")"
  resolved_root="$(cd "$REPO_ROOT" 2>/dev/null && pwd || printf '%s' "${REPO_ROOT%/}")"
  if [[ "$resolved_agents_dir" == "$resolved_source" || "$resolved_agents_dir" == "$resolved_root"* ]]; then
    fail "--agents-dir resolves inside this checkout ($resolved_agents_dir); refusing to overwrite the source tree"
    exit 2
  fi
  # Positive ownership check. Refusing only known-bad anchors still allowed `--agents-dir ~/.ssh`,
  # which then had `<dir>/<skill name>` deleted and rewritten. A destination is only ours to write
  # into when it is absent, empty, or already carries the manifest we write.
  if [[ -e "$agents_dir" && ! -d "$agents_dir" ]]; then
    fail "--agents-dir exists and is not a directory ($agents_dir)"
    exit 2
  fi
  if [[ -d "$agents_dir" && ! -f "$agents_dir/.hawk-manifest" ]] \
     && [[ -n "$(ls -A "$agents_dir" 2>/dev/null)" ]]; then
    if (( adopt )); then
      # --adopt is the path for an install made BEFORE the manifest existed. It does not weaken the
      # rule for anyone else: ownership is proven per entry, only for the entries this run will
      # replace, and a single failure aborts instead of overwriting. Entries that were not selected
      # are never inspected or touched.
      adopt_ok=0
      adopt_unproven=()
      for name in "${skills[@]}"; do
        should_install "$name" || continue
        cand="${agents_dir%/}/${prefix}${name}"
        [[ -e "$cand" || -L "$cand" ]] || continue
        # A symlink, a plain file, or a directory with no SKILL.md cannot be shown to be ours.
        if [[ -L "$cand" || ! -d "$cand" || ! -f "$cand/SKILL.md" ]] \
           || ! declared_matches "$cand/SKILL.md" "${prefix}${name}"; then
          adopt_unproven+=("${prefix}${name}")
          continue
        fi
        adopt_ok=$((adopt_ok + 1))
      done
      if (( ${#adopt_unproven[@]} > 0 )); then
        fail "--adopt cannot prove ownership of: ${adopt_unproven[*]}"
        fail "each must be a real directory holding a SKILL.md whose name matches; move them aside, or re-run without --adopt"
        exit 2
      fi
      warn "adopting $adopt_ok existing entr$([[ $adopt_ok -eq 1 ]] && echo y || echo ies) in $agents_dir (no manifest yet)"
    else
      fail "--agents-dir is not empty and has no .hawk-manifest ($agents_dir); refusing to write into a directory we do not own"
      fail "if this is a hawk install made before the manifest existed, re-run with --adopt"
      exit 2
    fi
  fi
  hr
  if (( dry_run )); then
    # `installed_skill_dirs` is only populated by a real run, so the dry-run plan used to say
    # "would mirror 0 skills" — the opposite of what a real run does. `count` is the number of skills
    # this run selected, which is the honest answer.
    printf '   %s+%s %s %s(would mirror %d skills)%s\n' \
      "${GREEN}" "${RESET}" "$agents_dir" "${DIM}" "$count" "${RESET}"
  else
    mkdir -p "$agents_dir"
    manifest="$agents_dir/.hawk-manifest"
    if ! tmp_manifest="$(mktemp -- "$agents_dir/.hawk-manifest.XXXXXX" 2>/dev/null)"; then
      fail "cannot create a temporary file in $agents_dir (is it writable?)"
      exit 1
    fi
    # Registered with the EXIT trap so a failure between here and the `mv` cannot leak the temp file.
    TMP_FILES_CLEANUP+=("$tmp_manifest")
    # Header records the install prefix so a reader can tell that installed skill bodies have
    # been rewritten (agent-name references) and should not be byte-compared with the source.
    printf '# hawk-manifest v1 prefix=%s\n' "$prefix" >"$tmp_manifest"
    # Preserve manifest lines for skills this run did not touch. Rows recorded under a DIFFERENT
    # prefix are dropped: they belong to another install namespace, their portable directories are
    # never refreshed by this run, and keeping them produced permanent "source missing" ghosts in
    # hawk-doctor.
    manifest_prev_prefix=""
    if [[ -f "$manifest" ]]; then
      manifest_prev_prefix="$(awk -F'prefix=' 'NR==1 && /^#/ {sub(/\n.*/, ""); print $2}' "$manifest")"
    fi
    if [[ -f "$manifest" && "$manifest_prev_prefix" == "$prefix" ]]; then
      while IFS=$'\t' read -r m_name m_hash m_src; do
        [[ -n "$m_name" ]] || continue
        [[ "$m_name" == \#* ]] && continue   # drop the old header; the new one is already written
        keep=1
        if (( ${#installed_skill_dirs[@]} > 0 )); then
          for d in "${installed_skill_dirs[@]}"; do
            [[ "$(basename "$d")" == "$m_name" ]] && keep=0
          done
        fi
        (( keep )) && printf '%s\t%s\t%s\n' "$m_name" "$m_hash" "$m_src" >>"$tmp_manifest"
      done <"$manifest"
    elif [[ -f "$manifest" ]]; then
      sub "manifest prefix changed ('${manifest_prev_prefix:-none}' → '${prefix:-none}'); replacing its entries"
    fi
    mirrored=0
    if (( ${#installed_skill_dirs[@]} > 0 )); then
      for d in "${installed_skill_dirs[@]}"; do
        pname="$(basename "$d")"
        # Never delete outside the destination: pname is a basename of a dir we just created.
        [[ -n "$pname" && "$pname" != "/" && "$pname" != "." && "$pname" != ".." ]] || continue
        rm -rf "${agents_dir%/}/$pname"
        cp -R "$d" "${agents_dir%/}/$pname"
        # Hash with the frontmatter `name:` value normalised, so a --prefix rewrite does not
        # look like source drift while body/description edits still do.
        phash="$(normalised_sha "$d/SKILL.md")" || {
          fail "no sha256 tool found (need sha256sum, shasum, or openssl) — cannot record the manifest"
          exit 1
        }
        # A remote (curl | bash) install copies the repo into a temp dir that the EXIT trap removes,
        # so recording an absolute source path there would make hawk-doctor report "source missing"
        # for every skill on the next run. Record `-` instead and let doctor skip the comparison.
        if [[ -n "$SCRIPT_DIR" ]]; then
          psrc="$SOURCE_DIR/${pname#"$prefix"}"
        else
          psrc="-"
        fi
        printf '%s\t%s\t%s\n' "$pname" "$phash" "$psrc" >>"$tmp_manifest"
        mirrored=$((mirrored + 1))
      done
    fi
    mv "$tmp_manifest" "$manifest"
    TMP_FILES_CLEANUP=()   # consumed: the temp file is now the manifest
    printf '   %s✓%s %s %s(%d skills mirrored)%s\n' \
      "${GREEN}" "${RESET}" "$agents_dir" "${DIM}" "$mirrored" "${RESET}"
    sub "portable copy written; run scripts/hawk-doctor.sh to check drift"
  fi
fi

# ─── statusline ────────────────────────────────────────────────────────────────

statusline_installed=0
statusline_settings_note=""

install_statusline() {
  local dest="$HOME/.claude/hawk-statusline.sh"
  local settings="$HOME/.claude/settings.json"
  # Explicit `bash <path>` — empirically what Claude Code runs cleanly.
  # Quote the path so $HOME-with-spaces still works.
  local cmd="bash \"$dest\""
  local ts
  ts="$(date +%s)-$$"   # date+pid: collision-free across rapid reruns

  if [[ ! -f "$STATUSLINE_SRC" ]]; then
    warn "statusline source missing at $STATUSLINE_SRC — skipping"
    return 1
  fi

  if (( dry_run )); then
    if [[ -f "$dest" ]]; then
      printf '   %s↻%s hawk-statusline.sh %s(would replace)%s\n' \
        "${YELLOW}" "${RESET}" "${DIM}" "${RESET}"
    else
      printf '   %s+%s hawk-statusline.sh %s(would install)%s\n' \
        "${GREEN}" "${RESET}" "${DIM}" "${RESET}"
    fi
    if [[ -f "$settings" ]]; then
      printf '   %s↻%s settings.json statusLine %s(would update)%s\n' \
        "${YELLOW}" "${RESET}" "${DIM}" "${RESET}"
    else
      printf '   %s+%s settings.json %s(would create)%s\n' \
        "${GREEN}" "${RESET}" "${DIM}" "${RESET}"
    fi
    statusline_installed=1
    return 0
  fi

  # Back up existing script if it exists and differs from what we ship.
  if [[ -f "$dest" ]] && ! cmp -s "$STATUSLINE_SRC" "$dest"; then
    cp "$dest" "${dest}.bak.${ts}"
  fi
  cp "$STATUSLINE_SRC" "$dest"
  chmod +x "$dest"
  printf '   %s✓%s hawk-statusline.sh %s→ %s%s\n' \
    "${GREEN}" "${RESET}" "${DIM}" "$dest" "${RESET}"

  # Update settings.json. jq is required for in-place edits; without it,
  # we only create from scratch and tell the user to merge by hand.
  if command -v jq >/dev/null 2>&1; then
    # Same-filesystem temp file so the rename is atomic.
    local tmp
    tmp="$(mktemp -- "$HOME/.claude/.settings.XXXXXX")"
    if [[ -f "$settings" ]]; then
      # Merge into any existing .statusLine — preserves user-set siblings
      # like `padding` and `hideVimModeIndicator`.
      if ! jq --arg cmd "$cmd" \
        '.statusLine = (.statusLine // {}) + {type:"command", command:$cmd}' \
        "$settings" >"$tmp" 2>/dev/null; then
        rm -f "$tmp"
        warn "could not parse $settings — leaving it untouched"
        statusline_settings_note="manual: add { \"statusLine\": { \"type\":\"command\", \"command\":\"$cmd\" } }"
        statusline_installed=1
        return 0
      fi
      cp "$settings" "${settings}.bak.${ts}"
      mv "$tmp" "$settings"
      printf '   %s✓%s settings.json statusLine %s(prev backed up)%s\n' \
        "${GREEN}" "${RESET}" "${DIM}" "${RESET}"
    else
      jq -n --arg cmd "$cmd" \
        '{statusLine:{type:"command", command:$cmd}}' >"$settings"
      rm -f "$tmp"
      printf '   %s✓%s settings.json %s(created)%s\n' \
        "${GREEN}" "${RESET}" "${DIM}" "${RESET}"
    fi
  else
    # No jq: escape inner quotes for JSON. (Path won't contain backslashes
    # on Unix; only the surrounding `"` from the bash invocation need it.)
    local cmd_json="${cmd//\"/\\\"}"
    if [[ -f "$settings" ]]; then
      warn "jq not found — settings.json left untouched"
      statusline_settings_note="manual: add { \"statusLine\": { \"type\":\"command\", \"command\":\"${cmd_json}\" } }"
    else
      cat >"$settings" <<EOF
{
  "statusLine": {
    "type": "command",
    "command": "${cmd_json}"
  }
}
EOF
      printf '   %s✓%s settings.json %s(created)%s\n' \
        "${GREEN}" "${RESET}" "${DIM}" "${RESET}"
    fi
  fi

  statusline_installed=1
  return 0
}

if [[ "$statusline_choice" == "yes" ]]; then
  printf '\n'
  if (( dry_run )); then
    step "Planning statusline install"
  else
    step "Installing statusline"
  fi
  hr
  install_statusline || true
  hr
fi

# ─── summary ───────────────────────────────────────────────────────────────────

printf '\n'
sl_line=""
if (( statusline_installed )); then
  sl_line="${BOLD}Statusline${RESET}  ${DIM}~/.claude/hawk-statusline.sh${RESET}"
fi

if (( dry_run )); then
  if [[ -n "$sl_line" ]]; then
    boxed \
      "${BOLD}Dry-run complete${RESET}" \
      "${DIM}$count skill(s) would be installed${RESET}" \
      "" \
      "$sl_line"
  else
    boxed \
      "${BOLD}Dry-run complete${RESET}" \
      "${DIM}$count skill(s) would be installed${RESET}"
  fi
else
  lines=(
    "${GREEN}✓${RESET} ${BOLD}Installed $count skill(s)${RESET}  ${DIM}($fresh new · $replaced replaced)${RESET}"
    ""
    "${BOLD}Try${RESET}   ${CYAN}/${prefix}coding-process${RESET}  ${CYAN}/${prefix}plan-small${RESET}  ${CYAN}/${prefix}code-audit${RESET}"
    "${BOLD}Read${RESET}  ${DIM}~/.claude/skills/${prefix}<name>/SKILL.md${RESET}"
    "${BOLD}Docs${RESET}  ${DIM}https://gitlab.com/${REPO}${RESET}"
  )
  if [[ -n "$sl_line" ]]; then
    lines+=("" "$sl_line")
  fi
  boxed "${lines[@]}"
  if [[ -n "$statusline_settings_note" ]]; then
    printf '\n'
    warn "$statusline_settings_note"
  fi
fi
printf '\n'
