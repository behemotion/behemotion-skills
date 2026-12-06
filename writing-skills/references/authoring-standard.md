# Authoring standard — detail and examples

## Contents

- Descriptions
- Names
- Conciseness
- Degrees of freedom
- Progressive disclosure
- Workflows and feedback loops
- Templates and examples
- Scripts
- Content rules
- Per-layer skill skeleton
- Pre-ship checklist

## Descriptions

The description is loaded for every installed skill, all the time; the body loads only when the description matches. It must answer "should this skill be read right now?".

Shape: `<What it does>. Use when <triggers>.` Third person. Concrete trigger words: user phrasings, file types, error messages, tool or layer names, symptoms.

```yaml
# Bad — vague, no triggers
description: Helps with documents.
# Bad — first/second person
description: I can help you review code.
# Bad — summarises the workflow; agents follow this and skip the body
description: Use when reviewing - dispatch a subagent, then fix Critical, then Important.
# Good
description: Extracts text and tables from PDF files, fills forms and merges documents. Use when working with PDF files or when the user mentions PDFs, forms or document extraction.
```

Put the main use case first: every description is loaded in every session, and runtimes truncate long ones (Claude Code cuts the listing at 1,536 chars and drops descriptions when the total budget runs out). Aim well under 1024.

For discipline skills, include the symptoms of being *about to* violate the rule ("when tempted to test after", "before claiming a fix works").

## Names

- Lowercase `a-z0-9` with single hyphens, ≤64 chars, equal to the folder name.
- Guidance skills: gerund form — `processing-pdfs`, `writing-plans`, `debugging-systematically`.
- Command skills a user types as `/name`: short verb, kept as is — `act`, `handoff`, `deploy`, `push`.
- Per-layer skills: the layer slug.
- Avoid vague names (`helper`, `utils`, `tools`) and reserved words (`claude`, `anthropic`).

## Conciseness

Every line competes with the conversation for context. Before keeping a sentence, ask whether a capable agent would get the step wrong without it.

```markdown
<!-- Bad: explains what the agent already knows -->
PDF (Portable Document Format) files are a common format that contain text and
images. To extract text you will need a library; there are many available...

<!-- Good -->
Extract text with pdfplumber:
    import pdfplumber
    with pdfplumber.open("file.pdf") as pdf:
        text = pdf.pages[0].extract_text()
```

Order matters: put the instructions that must survive at the top. A runtime may keep only the start of an invoked skill after compaction (Claude Code: the first ~5k tokens), and the body stays loaded as standing instructions rather than being re-read.

Tone: plain imperatives with the reason. No ALL-CAPS, "CRITICAL", threats, excuse tables or persuasion; current models follow instructions closely and over-apply shouted rules.

Cut: motivational prose, restated rules, "announce that you are using this skill", tables that repeat a list above them, history.

## Degrees of freedom

| Freedom | Use when | Form |
|---|---|---|
| High | many approaches are valid; context decides | prose heuristics, a checklist of concerns |
| Medium | a preferred pattern exists, variation is fine | pseudocode or a script with parameters |
| Low | the operation is fragile or must be exact | the exact command, "run exactly this, do not add flags" |

A narrow bridge with cliffs gets guardrails (low freedom); an open field gets a direction (high freedom).

## Progressive disclosure

SKILL.md is the overview and router; detail lives in files it links, loaded only when needed.

- Group by domain or by task (`references/finance.md`, `references/sales.md`) so one question loads one file.
- Link every reference file directly from SKILL.md, with a line saying when to read it.
- One level deep. Agents may only skim the head of a file reached through a chain.
- A reference file over 100 lines starts with `## Contents` so a partial read still shows its scope.
- Name files by content (`form-validation.md`, not `doc2.md`).

## Workflows and feedback loops

Break multi-step work into numbered steps, or give a checklist the agent copies and ticks:

```
- [ ] 1. Analyse the form (python3 scripts/analyze_form.py input.pdf)
- [ ] 2. Write field values to fields.json
- [ ] 3. Validate (python3 scripts/validate_fields.py fields.json)
- [ ] 4. Fill the form
- [ ] 5. Verify output
```

Quality-critical steps get a loop: run validator → fix errors → run again → proceed only when it passes. For risky batch operations, use plan-validate-execute: write the intended changes to a file, validate that file with a script, then apply.

Conditional branches name the observable condition: "Creating a new file → follow *Creating*. Editing an existing one → follow *Editing*."

## Templates and examples

- Output with a required shape: give the template. Say "use exactly this structure" when it is strict; "adapt as needed" when it is a default.
- Style that is easier shown than described: give input/output pairs.
- One excellent, complete, runnable example beats several thin ones.

## Scripts

- Solve the problem; do not punt errors back to the agent. Handle the missing file, the bad input, the permission error, and print what to do next.
- No voodoo constants: each magic number has a comment saying why that value (`TIMEOUT=30  # slowest upstream answers in ~20 s`).
- List required packages and check they are installed; do not assume.
- State intent: "Run `bash scripts/check.sh`" (execute) versus "See `scripts/check.sh` for the algorithm" (read).
- Prefer a script over generated code for anything deterministic and repeated: more reliable, and only its output costs context.
- MCP tools, where a skill uses them, are named fully qualified (`server:tool_name`, e.g. `gitea:list_repo_pull_requests`); per-layer skills prefer describing the CLI and MCP faces in Connectivity.

## Content rules

- **No time-sensitive text.** No "after August, use…", "currently", "new in". Keep the present behaviour; put retired behaviour under an "Old patterns" heading if it must stay.
- **Consistent terms.** Pick "field" or "box" or "element" and use it everywhere; same for "endpoint", "extract", "reviewer".
- **Not too many options.** "Use pdfplumber. For scanned PDFs needing OCR, use pdf2image with pytesseract." — a default plus the condition for the alternative.
- **Forward slashes** in every path.
- **No runtime tool names** (beheskills portability invariant). "Ask the user", not the name of a question tool; "dispatch a subagent", not the name of a task tool; "track the checklist", not a todo tool.

## Per-layer skill skeleton

For a BEHEMOTION layer's skill (CONVENTIONS §9), sections in this order:

1. **When to use** — the user intents and tasks that should trigger it.
2. **Connectivity** — every face the layer exposes (CLI invocation, MCP server and tool names, HTTP base URL) and how to tell which one the runtime has.
3. **Reading the output** — the output format and how to interpret it.
4. **Exit codes** — each code and what to do about it.
5. **Caveats** — degraded modes, limits, known traps.

`behecheck/SKILL.md` is the reference instance.

## Pre-ship checklist

```
- [ ] bash scripts/lint-skills.sh <folder> prints clean
- [ ] description: main use case first, what + "Use when" + real trigger words; no workflow summary
- [ ] the rules that matter most are in the first lines of the body; no shouting or excuse tables
- [ ] body is the minimum that fixed the observed baseline failures
- [ ] every reference file linked from SKILL.md, one level deep, ToC if >100 lines
- [ ] no runtime tool names, no dates, no superseded instructions inline
- [ ] scripts handle their own errors; constants justified; invoked via interpreter
- [ ] scenarios pass with the skill on each target model size
- [ ] public skill: README.md row added; non-public skill: lives under private/
```
