#!/usr/bin/env bash
# PostToolUse · Write|Edit — after a change to a beheskills skill, lint that skill and hand
# the errors straight back to Claude (the validate → fix → repeat loop of writing-skills).
source "$(dirname "$0")/_lib.sh"

path="$(field '.tool_input.file_path')"
skills="$BEHEMOTION_ROOT/beheskills"
case "$path" in "$skills"/.claude/*|"$skills"/vendor/*|"$skills"/docs/*) exit 0 ;; "$skills"/*) ;; *) exit 0 ;; esac

rel="${path#$skills/}"
case "$rel" in workflow/*|tools/*|private/*) dir="$(printf '%s' "$rel" | cut -d/ -f1-2)" ;; */*) dir="${rel%%/*}" ;; *) exit 0 ;; esac
[ -f "$skills/$dir/SKILL.md" ] || exit 0

out="$(cd "$skills" && bash scripts/lint-skills.sh "$dir" 2>&1)" && exit 0
block_after "lint-skills.sh found problems in $dir — fix them before moving on:
$out"
