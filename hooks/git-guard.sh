#!/usr/bin/env bash
# PreToolUse · Bash — git rules from CONVENTIONS §9/§11 and the land-clean skill.
#   1. In BEHEMOTION repos, commits and pushes go through omp (`omp -p "/skill:land-clean"`).
#      The umbrella's own backup commit runs inside snapshot-operator-docs.sh, so it is not
#      matched (the Bash command is `bash scripts/...`, not `git commit`).
#   2. In BEHEMOTION repos operator docs are local-only: never staged, never force-added.
#      (Other repos, e.g. UNIBANK, may track their AGENTS.md or .claude/ — not matched.)
#   3. Everywhere: no force-push to main/master, no --no-verify.
source "$(dirname "$0")/_lib.sh"

cmd="$(field '.tool_input.command')"
cwd="$(field '.cwd')"
[ -n "$cmd" ] || exit 0

# Normalise: one space, so "git   push" and "git -C x push" both match below.
c=" $(printf '%s' "$cmd" | tr -s '[:space:]' ' ') "
git_verb() { printf '%s' "$c" | grep -Eq "(^|[;&|( ])git( -C [^ ]+| -c [^ ]+)* $1( |$)"; }

if git_verb push && printf '%s' "$c" | grep -Eq ' (--force|-f|--force-with-lease)( |=)' \
   && printf '%s' "$c" | grep -Eq ' (main|master|origin/main|origin/master|HEAD:main)( |$)'; then
  deny "Force-pushing main/master is never done here. Integrate with a normal merge and push (land-clean Step 5)."
fi
if printf '%s' "$c" | grep -q -- ' --no-verify '; then
  deny "--no-verify skips the repo's hooks. Fix what the hook reports instead."
fi

if in_behemotion "$cwd" && git_verb add; then
  if printf '%s' "$c" | grep -Eq ' (-f|--force) ' \
     || printf '%s' "$c" | grep -Eq '(AGENTS|CLAUDE|CONNECTIONS|HANDOFF|HARNESS-DIVERGENCES)\.md|docs/handoffs|docs/history|\.claude/'; then
    deny "Operator docs (AGENTS.md, CLAUDE.md, CONNECTIONS.md, HANDOFF.md, HARNESS-DIVERGENCES.md, docs/handoffs/, docs/history/, .claude/) are local-only (CONVENTIONS §11). Do not stage them; the umbrella backs them up via scripts/snapshot-operator-docs.sh."
  fi
fi

if in_behemotion "$cwd" && { git_verb commit || git_verb push; }; then
  deny "In BEHEMOTION repos commits and pushes go through omp (CONVENTIONS §9): run \`omp -p \"/skill:land-clean\"\` from the repo root. Umbrella operator-doc backups: \`bash scripts/snapshot-operator-docs.sh --commit\`."
fi
exit 0
