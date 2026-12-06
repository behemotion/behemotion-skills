# Shared helpers for the BEHEMOTION Claude Code hooks. Sourced, not run.
# Each hook reads the event JSON on stdin once into $INPUT.

BEHEMOTION_ROOT="${BEHEMOTION_ROOT:-$HOME/Repo/BEHEMOTION}"
INPUT="$(cat)"

field() { printf '%s' "$INPUT" | jq -r "$1 // empty" 2>/dev/null; }

# in_behemotion PATH — true when PATH is the umbrella or inside one of its children
in_behemotion() { case "$1/" in "$BEHEMOTION_ROOT"/*) return 0 ;; esac; return 1; }

# PreToolUse decisions. Reason text goes to Claude (deny) or the user (ask).
deny() { jq -nc --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'; exit 0; }
ask()  { jq -nc --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'; exit 0; }

# context EVENT TEXT — inject TEXT into Claude's context (SessionStart, PostToolUse, PostToolUseFailure, …)
context() { jq -nc --arg e "$1" --arg t "$2" '{hookSpecificOutput:{hookEventName:$e,additionalContext:$t}}'; exit 0; }

# block_after REASON — PostToolUse/Stop: the tool already ran; tell Claude what to fix
block_after() { jq -nc --arg r "$1" '{decision:"block",reason:$r}'; exit 0; }

# notify TEXT — a line for the user only
notify() { jq -nc --arg m "$1" '{systemMessage:$m}'; exit 0; }
