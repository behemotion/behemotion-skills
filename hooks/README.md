# behemotion-hooks

Claude Code hooks that enforce the workflow rules that must hold every time. Skills only
advise; hooks are run by the harness, so a rule here cannot be skipped under pressure.
Each hook cites the rule it enforces. Rules tied to the BEHEMOTION harness act only
inside `$BEHEMOTION_ROOT` (default `~/Repo/BEHEMOTION`); elsewhere they stay silent.

| Hook | Event · matcher | Rule | Effect | Scope |
|---|---|---|---|---|
| `git-guard.sh` | PreToolUse · Bash | Commits and pushes go through `omp -p "/skill:land-clean"` (CONVENTIONS §9); operator docs are local-only (§11) | deny, naming the right command | BEHEMOTION |
| | | No force-push to main/master, no `--no-verify` | deny | everywhere |
| `secrets-guard.sh` | PreToolUse · Read, Bash | Private keys, `.env*`, the behetask key never get printed into the transcript | deny reading or `cat`; use by path is allowed | everywhere |
| `skill-source-guard.sh` | PreToolUse · Write\|Edit | Skills are edited only in `beheskills/` | install symlink → redirect to the canonical path; `sync.sh` copy or installed plugin copy → deny, unless marked `<!-- beheskills: local -->` on its own line | everywhere |
| `version-bump-guard.sh` | PreToolUse · Write\|Edit | Patch bumps only without explicit approval | a minor or major bump becomes a permission prompt | everywhere |
| `skill-lint.sh` | PostToolUse · Write\|Edit | `lint-skills.sh` must print `clean` | lint errors go straight back to Claude | beheskills |
| `debug-nudge.sh` | PostToolUseFailure · Bash | A failing test, build or lint → `debugging-systematically` before any fix | adds the reminder to Claude's context | everywhere |
| `handoff-inbox.sh` | SessionStart | Sessions resume from handoffs with `act` | lists the newest self-handoff and recent inbound handoffs | any repo with `docs/handoffs/` |
| `operator-docs-reminder.sh` | PostToolUse · Write\|Edit, then Stop | After an operator doc changes, run `snapshot-operator-docs.sh --commit` | one reminder to the user at the end of the turn | BEHEMOTION |

`hooks.json` wires them up; `_lib.sh` holds the shared output helpers. Every hook needs
`jq`; `skill-source-guard.sh` also needs `python3`.

## Install

As part of the plugin set — `bash scripts/install.sh` does it, or by hand:

```
/plugin marketplace add behemotion/behemotion-skills
/plugin install behemotion-hooks@behemotion-skills
```

## Test

```bash
bash hooks/tests/run.sh      # from the beheskills root; uses a throwaway BEHEMOTION_ROOT
```

Each hook reads the event JSON on stdin and prints its decision as JSON; no output means
the action is allowed. Hooks exit 0 even when they deny.

## Scope notes

- `omp` runs its own agent, so these hooks do not fire inside it; the `land-clean` run
  omp performs can still commit.
- The umbrella's backup commit happens inside `snapshot-operator-docs.sh`, so
  `git-guard` does not see a `git commit`.
- `git-guard` matches command text. It is a guardrail against accidents, not a security
  boundary: `sh -c` or a variable gets around it.
