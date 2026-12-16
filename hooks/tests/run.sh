#!/usr/bin/env bash
# Pipe-tests for the hooks: each case feeds an event payload to one hook and checks the
# decision it prints. Runs against a throwaway BEHEMOTION_ROOT, so it is safe anywhere.
#
# Usage: bash hooks/tests/run.sh        (from the beheskills root; exit 1 on any failure)
set -uo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export BEHEMOTION_ROOT="$tmp/BEHEMOTION" XDG_CACHE_HOME="$tmp/cache"
B="$BEHEMOTION_ROOT"
mkdir -p "$B/beheaxi/.claude/skills/handoff" "$B/beheaxi/.claude/skills/mine" "$tmp/elsewhere"

# A sync.sh copy whose prose mentions the marker (as the canonical handoff skill does)
printf -- '---\nname: handoff\n---\nA repo-specific skill carries `<!-- beheskills: local -->` on its own line.\n' \
  > "$B/beheaxi/.claude/skills/handoff/SKILL.md"
# A genuinely repo-local skill
printf -- '---\nname: mine\n---\n<!-- beheskills: local -->\nbody\n' > "$B/beheaxi/.claude/skills/mine/SKILL.md"

pass=0; failed=0
# check NAME HOOK EXPECT PAYLOAD — EXPECT: deny | ask | allow | context | block | notify
check() {
  local out got
  out="$(printf '%s' "$4" | bash "$here/$2.sh" 2>&1)"
  case "$out" in
    "") got=allow ;;
    *'"permissionDecision":"deny"'*) got=deny ;;
    *'"permissionDecision":"ask"'*) got=ask ;;
    *'"additionalContext"'*) got=context ;;
    *'"decision":"block"'*) got=block ;;
    *'"systemMessage"'*) got=notify ;;
    *) got="unexpected output: $out" ;;
  esac
  if [ "$got" = "$3" ]; then pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL  $1: expected $3, got $got"; fi
}
bash_ev() { jq -nc --arg c "$1" --arg d "$2" '{hook_event_name:"PreToolUse",tool_name:"Bash",cwd:$d,tool_input:{command:$c}}'; }
edit_ev() { jq -nc --arg p "$1" --arg o "${2:-}" --arg n "${3:-}" '{hook_event_name:"PreToolUse",tool_name:"Edit",tool_input:{file_path:$p,old_string:$o,new_string:$n}}'; }

# git-guard
check "commit in a BEHEMOTION repo"          git-guard deny  "$(bash_ev 'git commit -m x' "$B/beheaxi")"
check "push in a BEHEMOTION repo"            git-guard deny  "$(bash_ev 'git -C . push origin main' "$B/beheaxi")"
check "commit elsewhere"                     git-guard allow "$(bash_ev 'git commit -m x' "$tmp/elsewhere")"
check "force-push main anywhere"             git-guard deny  "$(bash_ev 'git push --force origin main' "$tmp/elsewhere")"
check "force-push a feature branch"          git-guard allow "$(bash_ev 'git push --force origin feat/x' "$tmp/elsewhere")"
check "--no-verify anywhere"                 git-guard deny  "$(bash_ev 'git commit --no-verify -m x' "$tmp/elsewhere")"
check "stage AGENTS.md in a BEHEMOTION repo" git-guard deny  "$(bash_ev 'git add AGENTS.md' "$B/beheaxi")"
check "stage AGENTS.md elsewhere"            git-guard allow "$(bash_ev 'git add AGENTS.md' "$tmp/elsewhere")"
check "stage .claude/ elsewhere"             git-guard allow "$(bash_ev 'git add .claude/skills/act' "$tmp/elsewhere")"
check "git add -f in a BEHEMOTION repo"      git-guard deny  "$(bash_ev 'git add -f x' "$B/beheaxi")"
check "git status"                           git-guard allow "$(bash_ev 'git status' "$B/beheaxi")"
check "snapshot script"                      git-guard allow "$(bash_ev 'bash scripts/snapshot-operator-docs.sh --commit' "$B")"

# secrets-guard
check "read a private key"   secrets-guard deny  '{"tool_name":"Read","tool_input":{"file_path":"/k/keys/beheaxi_ed25519"}}'
check "read a public key"    secrets-guard allow '{"tool_name":"Read","tool_input":{"file_path":"/k/keys/beheaxi_ed25519.pub"}}'
check "read .env"            secrets-guard deny  '{"tool_name":"Read","tool_input":{"file_path":"/r/app/.env"}}'
check "read .env.example"    secrets-guard deny  '{"tool_name":"Read","tool_input":{"file_path":"/r/app/.env.example"}}'
check "cat a key"            secrets-guard deny  "$(bash_ev 'cat ~/Srv/hostkey/remotelab/keys/x_ed25519' /)"
check "use a key by path"    secrets-guard allow "$(bash_ev 'ssh -i ~/k/x_ed25519 host' /)"
check "key into a variable"  secrets-guard allow "$(bash_ev 'K=$(cat ~/.config/behetask-key) cmd' /)"

# skill-source-guard
check "edit a sync.sh copy (marker only in prose)" skill-source-guard deny  "$(edit_ev "$B/beheaxi/.claude/skills/handoff/SKILL.md")"
check "edit a repo-local skill"                    skill-source-guard allow "$(edit_ev "$B/beheaxi/.claude/skills/mine/SKILL.md")"
check "edit an installed plugin copy"              skill-source-guard deny  "$(edit_ev "$HOME/.claude/plugins/cache/behemotion-skills/behemotion-workflow/0.1.0/skills/act/SKILL.md")"
check "edit a skill outside BEHEMOTION"            skill-source-guard allow "$(edit_ev "$tmp/elsewhere/.claude/skills/act/SKILL.md")"
check "edit an ordinary file"                      skill-source-guard allow "$(edit_ev "$B/beheaxi/src/main.py")"

# skill-lint: a skill in a skill-set folder (workflow/, tools/) is linted on edit
mkdir -p "$B/beheskills/scripts" "$B/beheskills/workflow/good" "$B/beheskills/tools/bad"
cp "$here/../scripts/lint-skills.sh" "$B/beheskills/scripts/"
printf -- '---\nname: good\ndescription: Does a thing. Use when a thing is needed.\n---\nbody\n' > "$B/beheskills/workflow/good/SKILL.md"
printf -- '---\nname: wrong\ndescription: Does a thing. Use when a thing is needed.\n---\nbody\n' > "$B/beheskills/tools/bad/SKILL.md"
post_ev() { jq -nc --arg p "$1" '{hook_event_name:"PostToolUse",tool_name:"Edit",tool_input:{file_path:$p}}'; }
check "edit a clean workflow skill" skill-lint allow "$(post_ev "$B/beheskills/workflow/good/SKILL.md")"
check "edit a broken tools skill"   skill-lint block "$(post_ev "$B/beheskills/tools/bad/SKILL.md")"

# version-bump-guard
check "patch bump"  version-bump-guard allow "$(edit_ev /r/pyproject.toml 'version = "0.1.2"' 'version = "0.1.3"')"
check "minor bump"  version-bump-guard ask   "$(edit_ev /r/pyproject.toml 'version = "0.1.2"' 'version = "0.2.0"')"
check "major bump"  version-bump-guard ask   "$(edit_ev /r/package.json '"version": "1.4.0"' '"version": "2.0.0"')"
check "other file"  version-bump-guard allow "$(edit_ev /r/README.md 'version = "0.1.2"' 'version = "0.2.0"')"

# debug-nudge
check "failing pytest" debug-nudge context '{"hook_event_name":"PostToolUseFailure","tool_input":{"command":"uv run pytest -q"}}'
check "failing ls"     debug-nudge allow   '{"hook_event_name":"PostToolUseFailure","tool_input":{"command":"ls nope"}}'

# handoff-inbox: newest self-handoff plus inbound handoffs, newest first
repo="$tmp/repo"; mkdir -p "$repo/docs/handoffs/self" "$repo/docs/handoffs/from-beheaxi"
git -C "$repo" init -q
touch "$repo/docs/handoffs/self/A.md" "$repo/docs/handoffs/from-beheaxi/old.md"
sleep 1; touch "$repo/docs/handoffs/from-beheaxi/new.md"
out="$(jq -nc --arg d "$repo" '{hook_event_name:"SessionStart",cwd:$d}' | bash "$here/handoff-inbox.sh")"
ctx="$(printf '%s' "$out" | jq -r '.hookSpecificOutput.additionalContext')"
if printf '%s' "$ctx" | grep -q 'self/A.md' \
   && [ "$(printf '%s\n' "$ctx" | grep -o 'from-beheaxi/[a-z]*\.md' | tr '\n' ' ')" = "from-beheaxi/new.md from-beheaxi/old.md " ]; then
  pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL  handoff-inbox listing: $ctx"; fi
check "no handoffs dir" handoff-inbox allow "$(jq -nc --arg d "$tmp/elsewhere" '{hook_event_name:"SessionStart",cwd:$d}')"

# operator-docs-reminder: a doc edit marks, Stop reminds once
check "edit a doc"      operator-docs-reminder allow  "$(jq -nc --arg p "$B/beheaxi/AGENTS.md" '{hook_event_name:"PostToolUse",tool_input:{file_path:$p}}')"
check "stop reminds"    operator-docs-reminder notify '{"hook_event_name":"Stop"}'
check "stop is quiet"   operator-docs-reminder allow  '{"hook_event_name":"Stop"}'

echo "hooks: $pass passed, $failed failed"
[ "$failed" -eq 0 ]
