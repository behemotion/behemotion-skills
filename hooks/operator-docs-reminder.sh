#!/usr/bin/env bash
# Two events, one rule (umbrella AGENTS.md): after changing any operator doc, run
# `bash scripts/snapshot-operator-docs.sh --commit` so the umbrella backs it up.
#   PostToolUse · Write|Edit  → record that an operator doc changed (a marker file)
#   Stop                      → remind once, then clear the marker
source "$(dirname "$0")/_lib.sh"

marker="${XDG_CACHE_HOME:-$HOME/.cache}/behemotion/operator-docs-dirty"

case "$(field '.hook_event_name')" in
  PostToolUse)
    p="$(field '.tool_input.file_path')"
    in_behemotion "$p" || exit 0
    printf '%s' "$p" | grep -Eq '/(AGENTS|CLAUDE|CONNECTIONS|HANDOFF|HARNESS-DIVERGENCES|DEPLOY)\.md$|/docs/(handoffs|history)/|/\.claude/skills/' || exit 0
    mkdir -p "$(dirname "$marker")" && printf '%s\n' "$p" >> "$marker"
    ;;
  Stop)
    [ -s "$marker" ] || exit 0
    n="$(sort -u "$marker" | wc -l | tr -d ' ')"; rm -f "$marker"
    notify "$n operator doc(s) changed this session. Back them up: bash $BEHEMOTION_ROOT/scripts/snapshot-operator-docs.sh --commit"
    ;;
esac
exit 0
