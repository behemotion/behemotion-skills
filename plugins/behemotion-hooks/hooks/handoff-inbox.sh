#!/usr/bin/env bash
# SessionStart (startup|resume|clear) — surface pending handoffs so a new session resumes
# with `act <file>` instead of rediscovering the work (global CLAUDE.md "Handoff is mandatory").
# Lists the newest self-handoff and inbound handoffs changed in the last RECENT_DAYS.
source "$(dirname "$0")/_lib.sh"

RECENT_DAYS=14   # inbound handoffs older than two weeks are usually already acted on
cwd="$(field '.cwd')"; [ -n "$cwd" ] || cwd="$PWD"
root="$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)" || exit 0
dir="$root/docs/handoffs"; [ -d "$dir" ] || exit 0

self="$(ls -t "$dir"/self/*.md 2>/dev/null | head -1)"
# Newest first via ls -t (portable; `stat -f` means different things on BSD and GNU).
recent=(); while IFS= read -r f; do recent+=("$f"); done < <(
  find "$dir" -path "$dir/self" -prune -o -name '*.md' -type f -mtime -"$RECENT_DAYS" -print 2>/dev/null)
inbound=""; [ "${#recent[@]}" -gt 0 ] && inbound="$(ls -t "${recent[@]}" | head -5)"
[ -n "$self" ] || [ -n "$inbound" ] || exit 0

msg="Pending handoffs in $(basename "$root") (resume one with skill act <file> if the user's request relates):"
[ -n "$self" ] && msg="$msg
- newest self-handoff: ${self#$root/}"
[ -n "$inbound" ] && msg="$msg
- inbound, last ${RECENT_DAYS}d:
$(printf '%s\n' "$inbound" | sed "s#^$root/#  - #")"
context SessionStart "$msg"
