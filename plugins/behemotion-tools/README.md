# behemotion-tools

Skills that teach a coding agent to drive the BEHEMOTION tools through their CLI or MCP faces. behecheck runs a hybrid static and model-assisted code review over a git range, paths or raw code and returns SARIF findings. behesid builds, checks, runs and compares system-dynamics models. behemath computes and checks numbers exactly — arithmetic, statistics, equations, calculus, finance and unit conversion — so the agent never computes them mentally. Each skill covers connectivity, reading the output, exit codes and caveats.

Generated from the canonical skill folders of [behemotion-skills](https://github.com/behemotion/behemotion-skills) by `scripts/build-plugins.sh` — edit `tools/<skill>/` there, not this copy.

## Install

```
/plugin marketplace add behemotion/behemotion-skills
/plugin install behemotion-tools@behemotion-skills
```

Skills are namespaced as `/behemotion-tools:<skill>`.

## Contents

| Part | What it does |
|---|---|
| `behecheck` | Runs behecheck, the BEHEMOTION hybrid code-review layer (deterministic ast-grep rules plus LLM triage and semantic review), over a git range, file paths or raw code through its CLI or MCP surface, and reads the SARIF v2.1.0 findings. |
| `behemath` | Computes exact arithmetic, percentages, rounding, table statistics, equations, derivatives and integrals, loans, NPV and IRR, and unit conversions with behemath over MCP (behemath_* tools) or its CLI, and checks the arithmetic stated in a text. |
| `behesid` | Builds, changes, checks and simulates system dynamics models with behesid over MCP (behesid_* tools) or its CLI: orient with inspect and loops, change the model only through apply, verify with validate and run, and hand the change to a human for review. |

## Licence

MIT — see [LICENSE](LICENSE). Third-party attributions: [NOTICE.md](NOTICE.md).
