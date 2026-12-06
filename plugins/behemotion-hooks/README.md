# behemotion-hooks

Claude Code hooks that enforce the rules of the behemotion-workflow skills every time instead of only advising them. They deny force-pushes to main and --no-verify, keep private keys and .env files out of the transcript, stop edits to installed skill copies, turn minor or major version bumps into a permission prompt, lint skills on save, remind the agent to debug systematically when a test or build fails, and list pending handoffs when a session starts. Rules specific to the BEHEMOTION harness act only inside its checkout.

Generated from the canonical skill folders of [behemotion-skills](https://github.com/behemotion/behemotion-skills) by `scripts/build-plugins.sh` — edit the top-level folders there, not this copy.

## Install

```
/plugin marketplace add behemotion/behemotion-skills
/plugin install behemotion-hooks@behemotion-skills
```

Skills are namespaced as `/behemotion-hooks:<skill>`.

## Contents

| Part | What it does |
|---|---|
| hooks | See [hooks/README.md](hooks/README.md) for each hook, its rule and its scope. |

## Licence

MIT — see [LICENSE](LICENSE). Third-party attributions: [NOTICE.md](NOTICE.md).
