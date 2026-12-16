#!/usr/bin/env bash
# Lint every skill in beheskills against the authoring standard
# (Anthropic skill best practices + agentskills.io spec; see writing-skills/SKILL.md).
#
# Usage: bash scripts/lint-skills.sh [SKILL_DIR ...]
#   No args: every skill under workflow/, tools/, private/ and vendor/ (SKILL_ROOTS), and a
#   SKILL.md anywhere else at repo depth 2 is an error (it would ship in no bundle).
# Exit 0 = clean, 1 = errors (one line per error: <path>: <problem>).
# vendor/ skills are third-party and only get the hard checks (frontmatter parses, name, description length).

set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

MAX_BODY_LINES=500      # Anthropic: keep SKILL.md body under 500 lines
MAX_DESC_CHARS=1024     # spec + Anthropic hard limit
SOFT_DESC_CHARS=600     # every description loads in every session; Claude Code drops them when the listing budget (~1% of context) runs out
MAX_NAME_CHARS=64       # spec + Anthropic hard limit
TOC_THRESHOLD=100       # reference files longer than this need a table of contents
SKILL_ROOTS=(workflow tools private vendor)   # workflow/ and tools/ are the two published skill sets

if [ $# -gt 0 ]; then
  dirs=("$@")
else
  dirs=()
  while IFS= read -r f; do dirs+=("$(dirname "$f")"); done < <(
    for r in "${SKILL_ROOTS[@]}"; do [ -d "$r" ] && find "$r" -mindepth 2 -maxdepth 2 -name SKILL.md; done | sort
  )
fi

errors=0
err() { echo "$1: $2"; errors=$((errors + 1)); }

# Full runs only: a skill folder outside the skill roots ships in no bundle.
if [ $# -eq 0 ]; then
  for f in */SKILL.md; do
    [ -f "$f" ] && err "${f%/SKILL.md}" "skill outside ${SKILL_ROOTS[*]} — move it to workflow/ (agent workflow) or tools/ (runs a BEHEMOTION tool)"
  done
fi

# tone_check FILE — legacy discipline idiom and shouted imperatives, outside code fences.
# A quoted or backticked word ("CRITICAL", `NEVER`) is a mention, not a use.
tone_check() {
  awk -v F="$1" '
    /^[[:space:]]*```/ { fence = !fence; next }
    fence { next }
    tolower($0) ~ /iron law|red flags|rationali[sz]ation table|letter of the rule|human partner/ { print F ":" NR ": legacy discipline idiom — state the rule once with its reason" }
    $0 ~ /(^|[^A-Za-z"`])(CRITICAL|MUST|NEVER|ALWAYS|IMPORTANT|REQUIRED|MANDATORY)([^A-Za-z"`]|$)/ { print F ":" NR ": shouted imperative — use a plain imperative with the reason" }
  ' "$1"
}

# skill_exists NAME — a referenced skill lives in one of the skill roots
skill_exists() { local r; for r in "${SKILL_ROOTS[@]}"; do [ -f "$r/$1/SKILL.md" ] && return 0; done; return 1; }

for d in "${dirs[@]}"; do
  d="${d%/}"
  f="$d/SKILL.md"
  [ -f "$f" ] || { err "$d" "no SKILL.md"; continue; }
  vendor=0; case "$d" in vendor/*) vendor=1 ;; esac

  if [ "$(head -1 "$f")" != "---" ]; then err "$f" "frontmatter must start on line 1 with ---"; continue; fi
  fm_end=$(awk 'NR>1 && /^---$/ {print NR; exit}' "$f")
  [ -n "$fm_end" ] || { err "$f" "unterminated frontmatter"; continue; }

  fm="$(sed -n "2,$((fm_end - 1))p" "$f")"
  name="$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p' | head -1 | sed 's/^["'\'']//; s/["'\'']$//')"
  # description may be single-line or a folded/literal block (>- / |)
  desc="$(printf '%s\n' "$fm" | awk '
    /^description:/ { sub(/^description:[[:space:]]*/, ""); blk=1; if ($0 !~ /^[>|][-+]?$/) printf "%s ", $0; next }
    blk && /^[[:space:]]+/ { sub(/^[[:space:]]+/, ""); printf "%s ", $0; next }
    blk { exit }')"
  desc="$(printf '%s' "$desc" | sed 's/[[:space:]]*$//; s/^["'\'']//; s/["'\'']$//')"

  base="$(basename "$d")"
  [ -n "$name" ] || err "$f" "missing name"
  [ -n "$desc" ] || err "$f" "missing description"
  if [ -n "$name" ]; then
    [ "${#name}" -le $MAX_NAME_CHARS ] || err "$f" "name longer than $MAX_NAME_CHARS chars"
    printf '%s' "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || err "$f" "name '$name' must be lowercase a-z0-9 with single inner hyphens"
    [ "$name" = "$base" ] || err "$f" "name '$name' must match folder '$base'"
  fi
  [ "${#desc}" -le $MAX_DESC_CHARS ] || err "$f" "description is ${#desc} chars (max $MAX_DESC_CHARS)"
  [ "$vendor" -eq 1 ] && continue
  [ "${#desc}" -le $SOFT_DESC_CHARS ] || err "$f" "description is ${#desc} chars (keep it under $SOFT_DESC_CHARS: main use case first, no workflow summary)"

  printf '%s' "$name" | grep -Eq 'claude|anthropic' && err "$f" "name must not contain reserved words claude/anthropic"
  printf '%s' "$desc" | grep -q 'Use when' || err "$f" "description must contain 'Use when <triggers>'"
  printf '%s' "$desc" | grep -Eq '^Use when' && err "$f" "description must start with what the skill does (third person), then 'Use when'"
  printf '%s' "$desc" | grep -Eqi '(^|[^a-z])(I can|I will|you can|you should|helps you)([^a-z]|$)' && err "$f" "description must be third person (no I/you)"
  printf '%s' "$desc" | grep -Eq '<[a-zA-Z/][^>]*>' && err "$f" "description must not contain XML tags"

  keys="$(printf '%s\n' "$fm" | grep -E '^[a-zA-Z_-]+:' | sed 's/:.*//' | sort -u)"
  for k in $keys; do
    case "$k" in name|description|license|compatibility|metadata|allowed-tools) ;;
      *) err "$f" "frontmatter key '$k' is not portable (allowed: name description license compatibility metadata allowed-tools)" ;;
    esac
  done

  body_lines=$(( $(wc -l < "$f") - fm_end ))
  [ "$body_lines" -le $MAX_BODY_LINES ] || err "$f" "body is $body_lines lines (max $MAX_BODY_LINES) — move detail to reference files"
  grep -n '\\\\\|[A-Za-z]:\\' "$f" | grep -v '```' | grep -Eq '[A-Za-z]\\[A-Za-z]' && err "$f" "Windows-style path; use forward slashes"
  # every .md in the skill folder: tone, and every `skill \`name\`` reference resolves
  while IFS= read -r md; do
    while IFS= read -r line; do [ -n "$line" ] && { echo "$line"; errors=$((errors + 1)); }; done < <(tone_check "$md")
    for s in $(grep -oE 'skill `[a-z0-9-]+`' "$md" | sed -E 's/skill `(.*)`/\1/' | sort -u); do
      skill_exists "$s" || err "$md" "references skill '$s', which does not exist"
    done
  done < <(find "$d" -name '*.md' -type f | sort)

  # orphans: a reference .md that SKILL.md never links is found only by luck
  while IFS= read -r md; do
    rel="${md#$d/}"
    grep -qF "$rel" "$f" || err "$md" "not linked from SKILL.md — link it with a line saying when to read it, or delete it"
  done < <(find "$d" -name '*.md' -type f ! -name SKILL.md ! -path '*/scripts/*' | sort)

  # reference files: one level deep, ToC when long
  while IFS= read -r ref; do
    [ -f "$d/$ref" ] || { err "$f" "links missing file $ref"; continue; }
    case "$ref" in *.md)
      lines=$(wc -l < "$d/$ref")
      if [ "$lines" -gt $TOC_THRESHOLD ] && ! head -30 "$d/$ref" | grep -Eqi '^#+ *(contents|table of contents)'; then
        err "$d/$ref" "$lines lines and no '## Contents' section near the top"
      fi
      while IFS= read -r nested; do
        [ -n "$nested" ] && [ -f "$d/$(dirname "$ref")/$nested" ] && err "$d/$ref" "links further file $nested — keep references one level deep from SKILL.md"
      done < <(grep -Eo '\]\(\.?/?[^)#:]+\.md\)' "$d/$ref" | sed -E 's/^\]\(\.?\/?//; s/\)$//' | sort -u)
    ;; esac
  done < <(grep -Eo '\]\(\.?/?[^)#:]+\)' "$f" | sed -E 's/^\]\(\.?\/?//; s/\)$//' | grep -v '^\.\.' | grep -v '^https\?' | grep -E '^[A-Za-z0-9_./-]+$' | sort -u)
done

# Full runs only: the plugin bundles must match a fresh build of the canonical folders.
if [ $# -eq 0 ] && [ -f scripts/plugins.json ]; then
  bash scripts/build-plugins.sh --check >/dev/null 2>&1 \
    || err "plugins/" "out of date with the skill folders — run: bash scripts/build-plugins.sh (and bump the patch version in scripts/plugins.json)"
fi
# Full runs only: the hooks must pass their pipe-tests.
if [ $# -eq 0 ] && [ -f hooks/tests/run.sh ]; then
  bash hooks/tests/run.sh >/dev/null 2>&1 || err "hooks/" "pipe-tests fail — run: bash hooks/tests/run.sh"
fi

if [ "$errors" -eq 0 ]; then echo "clean (${#dirs[@]} skills)"; exit 0; fi
echo "$errors error(s) in ${#dirs[@]} skills" >&2
exit 1
