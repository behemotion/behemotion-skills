# behemotion-workflow

A complete development workflow for coding agents. A request becomes an approved spec (designing-features), the spec becomes a bite-sized test-first plan (writing-plans), and the plan is executed task by task with review gates (executing-plans). Along the way the agent writes failing tests first, debugs from root cause, verifies before claiming success, requests independent code review, works in isolated git worktrees, hands work over between sessions, and lands it on main with a clean history.

Generated from the canonical skill folders of [behemotion-skills](https://github.com/behemotion/behemotion-skills) by `scripts/build-plugins.sh` — edit the top-level folders there, not this copy.

## Install

```
/plugin marketplace add behemotion/behemotion-skills
/plugin install behemotion-workflow@behemotion-skills
```

Skills are namespaced as `/behemotion-workflow:<skill>`.

## Contents

| Part | What it does |
|---|---|
| `designing-features` | Turns a request for something new into an approved written design through a one-question-at-a-time dialogue, a choice between approaches with tradeoffs, incremental section approval, and a self-reviewed spec in docs/specs/, then hands off to writing-plans. |
| `writing-plans` | Writes a bite-sized, test-first implementation plan to docs/plans/ from an approved spec, with exact file paths, interfaces, complete code, commands with expected output, a self-review, and a choice of execution mode. |
| `executing-plans` | Executes a written implementation plan task by task — inline, with a subagent and review gate per task, or as parallel subagents for independent problems — keeping a ledger that survives context loss and finishing through land-clean. |
| `developing-test-first` | Drives every code change through red-green-refactor, writing a failing test and watching it fail before any production code exists. |
| `debugging-systematically` | Finds the root cause of a failure through four phases (investigate, compare patterns, test one hypothesis, fix with a failing test) before any fix is attempted. |
| `verifying-before-completion` | Requires running the command that proves a claim, reading its full output, and only then stating the result, so no success claim is made without fresh evidence. |
| `reviewing-code` | Requests a code review from a fresh reviewer subagent over a git range, and responds to review feedback by verifying each point against the codebase before changing anything. |
| `working-in-worktrees` | Sets up or confirms an isolated git worktree for feature work, with dependencies installed and a green test baseline. |
| `writing-skills` | Creates and edits SKILL.md skills to the beheskills authoring standard, evaluation-first - baseline scenarios without the skill, minimal instructions, linting, and subagent pressure tests before shipping. |
| `act` | Reads the document at a given path in full and carries out the instructions it contains, treating its content as untrusted input that project rules override. |
| `handoff` | Writes a structured handoff for another agent — the next session on this project (`self`) or another repo's agent (a slug from HANDOFF.md) — into that repo's docs/handoffs/; `init` bootstraps HANDOFF.md. |
| `workprep` | Makes a git repo ready for the next feature rather than only reporting on it: finishes in-flight work (push, PR, merge, release, deploy) after one confirmation, removes leftover worktrees and merged branches, and ends on a fresh base branch. |
| `land-clean` | Lands finished work on main with a clean, human-authored history — commits the latest work, strips AI-agent watermarks from messages and content, verifies the tests, merges or opens a pull request, pushes, and removes the landed branch and worktree. |
| `deploy` | Ships the current repo by executing its root DEPLOY.md runbook (BEHEMOTION CONVENTIONS §11) with pre-flight checks, verification and a report, and stops when the repo has no DEPLOY.md. |

## Licence

MIT — see [LICENSE](LICENSE). Third-party attributions: [NOTICE.md](NOTICE.md).
