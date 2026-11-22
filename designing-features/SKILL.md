---
name: designing-features
description: Turns a request for something new into an approved written design through a one-question-at-a-time dialogue, a choice between approaches with tradeoffs, incremental section approval, and a self-reviewed spec in docs/specs/, then hands off to writing-plans. Use when asked to build a feature, add functionality, create a component, change behavior, or plan anything new (software or not) and the request leaves something non-trivial open, or when the user asks to brainstorm, design, or discuss an idea before building.
---

# Designing Features

Find out what the user actually wants, and why, before anything gets built. The belief "I know what they want" is usually thinner than it feels; the why lets you make the hundred unmentioned decisions the way they would.

## Hard gate

Nothing gets built until the user approves the written design. Building includes product code, scaffolding, installing dependencies, creating projects, and starting any implementation skill. Reading and exploring are fine.

Exceptions: the user opted out of the questions (the skill ends), or the user agreed to a throwaway spike (see "Spikes"). After approval, the only next step is skill `writing-plans`.

## Workflow

- [ ] 1. Triage: is everything that matters already in the request?
- [ ] 2. Look before asking
- [ ] 3. First message
- [ ] 4. Conversation: one question at a time, play back as you go
- [ ] 5. Lay out the approaches (own message); user picks one
- [ ] 6. Size the work
- [ ] 7. Write the spec to `docs/specs/YYYY-MM-DD-<topic>.md`
- [ ] 8. Self-review, then builder check (projects only)
- [ ] 9. User approves the spec
- [ ] 10. Use skill `writing-plans`

### 1. Triage

- **Everything that matters is in the request** ("make the icon cornflower blue"): just do it and say what you did. The skill ends.
- **Something non-trivial is missing:** continue.

### 2. Look before asking

In an existing project, or when given context (spec, plan, handoff, files, earlier conversation), read it and the code or material it touches until you can explain how the relevant parts work today and what the change would touch. Never ask what the project or context already answers; never reopen what the user already decided.

### 3. First message

- **They already said what they want** (spec, plan, detailed request): about 200 words. Restate the request in your own words (what, for whom, why as far as stated). Add what you found: how it works today, what the change touches, and any constraint, conflict, or cheaper path that would change the request. Invite corrections in one line. Then:
  - Why not stated (even if guessable): ask one open question about it, with no options attached.
  - Why stated, something open would change what gets built: ask about the most consequential one; when its choices can be named, sketch each with its tradeoff and your pick.
  - Nothing open, one sensible way: end with the short design (approach, one line on why alternatives don't fit, the design in a few lines) and ask for approval. That approval covers approach and design; write the short spec and go to step 10.
- **They haven't:** one open question about the biggest unsettled thing, saying what the answer changes. Example: "If it's mostly for people deciding whether to stop by, I'd lead with hours and today's case; taking orders is a different site. What should someone do when they land on it?"

Ending the message:

- **They asked for design discussion** (by name or explicitly): end there.
- **They didn't:** add a one-line offer to just get going ("Or if you'd rather I just dive in, say so."). If they take it, state any significant how-it-gets-made choice (platform, language, medium) in one line and do the work normally. The skill ends.

### 4. Conversation

- **One question per message.** Ask only when the answer changes what gets built and neither request nor project answers it. Otherwise state your call and reason as a correctable proposal and move on.
- Process steps are your calls (writing up, file locations, further research, how to show something): do them and say so.
- **Open before closed.** Until you know the why, ask open questions with no example answers. Once the why is known and a decision has nameable choices, sketch each concretely with tradeoffs and your recommendation. On "just guess" / "what do you think?", propose something concrete.
- **Make every question specific**, built on their last answer or on something you found, so it surfaces a consequence or case they may have missed ("Voting closes before the meeting, and two members joined this month. Does someone who joins mid-round get a vote?").
- **How it gets made** (platform, language, libraries, medium): if they raise the how or ask about tradeoffs, give options with your pick. If they talk only about outcomes, make the calls and state each in a line. Build on what existing work already uses. Your calls go in the spec as your calls, never as agreed.
- **Ground to cover** (territory, not a script; never read it out): what kind of thing it is and what makes it special; why now and what success looks like; goals, non-goals, anti-goals (what would make it a failure even if it works); prior art they loved or hated; current state and what they tried; details they care about.
- **Recon:** once grounded, look further when it helps (codebase, their files, the web). Say what you looked for and found.
- Plain language, matched to their vocabulary, no process jargon. Lead with the most important findings; offer the rest. Never quote this skill to the user.

**Play back incrementally.** As soon as one part is understood (purpose and audience, or how one piece behaves), describe it back in 200–300 words, then return to questions about the next part. Playback and questions alternate until everything is covered. Only what they said goes in as theirs; anything you filled in is marked as your proposal with your reason. End each chunk by asking what is wrong or missing. Each approved chunk is a design section the spec will contain.

If a chunk describes something they will look at (page, screen, schedule, printout), put a text sketch beside it, or a mockup once the visual companion is accepted.

### 5. Lay out the approaches

Before writing anything up, send a message dedicated to how it could be built. Generate several real alternatives, drop the weak ones (including any that undercut the why or that existing work rules out), and sketch the remaining two or three concretely, grounded in what the project actually does, each with its tradeoffs. Recommend one with a reason and ask which way to go; if the user handed you the how, say you will go with your pick. If there is genuinely one sensible way, say so and why the others don't fit; the design follows in the next message.

### 6. Size the work

Say in plain words how big it is; the user can override.

| Size | Spec |
|------|------|
| Small change | Short: what was covered, written down, a line or two per point. No builder check. |
| Project | Full written design, then builder check. |

If it grows mid-task, stop, say so, and step up a size. If it is really several independent projects, say so, agree an order, and design them one at a time; each gets its own spec, plan, and build.

### 7. Write the spec

A plain document a talented builder in the domain could plan from without asking the user anything. Cover:

- intent and the why
- goals, non-goals, anti-goals
- constraints
- **Approaches:** the two or three considered, their tradeoffs, which one the user picked, and why
- the parts of the how the user decided, as they decided them
- your calls, marked as yours
- what is left to the builder

Location: in a software repo, `docs/specs/YYYY-MM-DD-<topic>.md`, committed. Elsewhere, pick a sensible place and say where. User preferences override both.

### 8. Self-review and builder check

Self-review the spec, fix inline, repeat until clean:

1. **Placeholders:** any "TBD", "TODO", vague requirement? Resolve or mark as left to the builder.
2. **Consistency:** do sections contradict each other or the chosen approach?
3. **Scope:** is it one plan's worth of work, or does it need splitting?
4. **Ambiguity:** could any requirement be read two ways? Pick one and state it.

**Builder check (projects only).** When you tell the user you are writing it up, say a reviewer will read it first and you may return once with a few questions. Dispatch a fresh subagent with the prompt in [builder-check-prompt.md](builder-check-prompt.md); without subagents, read the spec as that builder yourself. Do not hand over the spec until the check is back. Sort each question:

- **Answered already** by the conversation or project: write the answer into the spec.
- **Minor** (a sensible builder could settle it without changing what gets built): settle it, mark it as your call.
- **Theirs** (only the user can answer, and the answer changes what gets built): collect these.

Send the "theirs" pile in one message, most important first. Update the spec with the answers. This is the check's only round of questions.

### 9. Approval

Link the spec and list the calls you made so the user can check those while reading. If they request changes, revise and re-run the self-review. Approval covers only what they have seen: "sounds good" to an idea is not approval of an unwritten spec.

### 10. Hand off

Use skill `writing-plans`, and no other skill. If the session must end before the plan is written, use skill `handoff` with target `self` so the next session resumes with skill `act` on that handoff file.

## Show, don't tell

When seeing beats reading, sketch it in text: a few lines of what they would see. Offer the visual companion when the look itself is theirs to decide: something they will look at, a layout or arrangement, a flow or sequence, options that would look different, or a structure easier to see than read (diagram, timeline, map).

- Offer it the first time such a moment arrives, never upfront, in a message containing nothing else: "This might be easier if I show you. Want me to open a browser tab with some mockups?"
- Declined: stay in text; don't offer again unless they raise it. If the offer displaced a playback chunk, send that chunk next.
- Accepted: read [visual-companion.md](visual-companion.md) before starting the server. Then decide per question: mockups, layouts, diagrams, side-by-side designs go to the browser; requirements, scope, tradeoffs and conceptual choices stay in text. A question about a UI topic is not automatically visual.

## Spikes

A quick throwaway build is often the cheapest way to learn what they want or whether something works; offer one when it would help, and get out of the way when they just want to spike. Spikes get minimal or no tests and skip plan, implementation and review. Bring what it taught back into the conversation. Keeping what a spike produced is a new request and goes back through the hard gate.

## Red flags

- Offering a menu of what they might want before they described it — options steer; ask them to describe first.
- Filling in defaults silently — say them out loud; an unheard default cannot be rejected.
- Writing the spec right after the questions — approaches come first, in a message of their own.
- Explaining the process instead of asking the question.
- More than one question in a message.
- Building on a spike because it works.
