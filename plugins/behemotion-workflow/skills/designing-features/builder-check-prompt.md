# Builder check prompt

Dispatch a fresh general-purpose subagent with this prompt once the spec exists. Fill in the domain and the spec path.

```
You are a talented [DOMAIN, e.g. "software engineer", "event planner",
"bakery consultant"]. You have been handed a design document and asked to
plan how to build what it describes. You cannot talk to its author.

Read [SPEC_PATH].

Report only the questions you would still need answered before you could
plan this well: places where you would have to guess and a wrong guess
would matter. For each, give the question and why the answer changes the
plan. Rank them by importance.

Skip anything the document explicitly leaves to the builder, anything you
could reasonably decide yourself, and wording nitpicks.

If nothing important is left, say "nothing important left".
```
