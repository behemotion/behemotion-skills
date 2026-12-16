#!/usr/bin/env bash
# PreToolUse · Write|Edit — skills are edited only in beheskills' skill folders
# (workflow/, tools/, private/, vendor/)
# (global CLAUDE.md "Skills and the development workflow"; beheskills AGENTS.md invariants).
#   - ~/.claude/skills/<x> is a symlink made by install.sh → redirect to the real file.
#   - <repo>/.claude/skills/ and .opencode/skills/ hold copies written by sync.sh → refuse,
#     unless the skill marks itself `beheskills: local` on its own line (as sync.sh checks;
#     the canonical texts mention the marker in prose, which must not count).
#   - ~/.claude/plugins/ holds installed plugin copies → refuse, point at beheskills.
source "$(dirname "$0")/_lib.sh"

path="$(field '.tool_input.file_path')"
skills="$BEHEMOTION_ROOT/beheskills"
# canonical NAME — the skill's source folder in beheskills (first skill root that holds it)
canonical() { local r; for r in workflow tools private vendor; do [ -d "$skills/$r/$1" ] && { echo "$skills/$r/$1/"; return; }; done; echo "$skills/<workflow|tools>/$1/"; }
case "$path" in
  */.claude/plugins/*/skills/*)
    name="$(printf '%s' "$path" | sed -E 's#.*/skills/([^/]+).*#\1#')"
    deny "That is an installed plugin copy; it is replaced on the next plugin update. Edit $(canonical "$name"), run bash scripts/build-plugins.sh, bump the plugin's patch version in scripts/plugins.json." ;;
  */.claude/skills/*|*/.opencode/skills/*|*/.agents/skills/*) ;;
  *) exit 0 ;;
esac
real="$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$path" 2>/dev/null)"

# Symlinked install (~/.claude/skills/<x> → beheskills/<x>): point at the canonical path.
if [ -n "$real" ] && [ "$real" != "$path" ] && case "$real" in "$skills"/.claude/*) false ;; "$skills"/*) true ;; *) false ;; esac; then
  deny "That path is an install symlink. Edit the canonical file instead: $real"
fi

# Copy inside a BEHEMOTION repo written by sync.sh.
if in_behemotion "$path"; then
  skill_dir="$(printf '%s' "$path" | sed -E 's#(.*/\.(claude|opencode)/skills/[^/]+).*#\1#')"
  grep -qsxE '[[:space:]]*<!-- beheskills: local -->[[:space:]]*' "$skill_dir/SKILL.md" && exit 0
  name="$(basename "$skill_dir")"
  deny "Installed copy written by beheskills/workflow/handoff/scripts/sync.sh; edits here are overwritten. Edit $(canonical "$name"), lint it, then re-sync."
fi
exit 0
