# Visual companion

A local browser tab for mockups, diagrams, and side-by-side options. All script paths below are relative to this skill's folder.

## Contents

- How it works
- Starting a session
- The loop
- Writing content fragments
- CSS classes
- Browser events
- Design tips
- Stopping

## How it works

`scripts/server.cjs` (Node, no dependencies) watches a screen directory and serves the newest HTML file in it. Write a file to `screen_dir`; the user sees it and can click options; clicks are appended to `state_dir/events`, which you read on your next turn.

A file starting with `<!DOCTYPE` or `<html` is served as-is (only the helper script is injected). Anything else is a **content fragment** and is wrapped in `scripts/frame-template.html` (header, theme CSS, connection status, selection helpers). Write fragments by default.

## Starting a session

Start only after the user accepts the companion:

```bash
bash scripts/start-server.sh --project-dir /path/to/project --open
```

It prints one JSON line:

```json
{"type":"server-started","port":52341,"url":"http://localhost:52341/?key=ab12…",
 "screen_dir":"/path/to/project/.design-companion/12345-1706000000/content",
 "state_dir":"/path/to/project/.design-companion/12345-1706000000/state"}
```

- Save `screen_dir` and `state_dir`. The same JSON is written to `state_dir/server-info`; read it if the output was not captured.
- **Always give the user the complete `url`, including `?key=…`.** The server rejects requests without the key; a bare `http://host:port` will not work. After first load a cookie carries the key.
- `--open` opens the browser when the first screen is pushed. Still share the URL (headless or remote setups will not auto-open).
- `--project-dir` keeps mockups under `<project>/.design-companion/` and lets a restart reuse the same port and key, so an open tab reconnects. Without it, files go to `/tmp` and are deleted on stop. Ask the user to add `.design-companion/` to `.gitignore` if missing.
- The script backgrounds the server by default. If the runtime reaps detached processes (Windows/Git Bash and `CODEX_CI` are auto-detected), pass `--foreground` and launch the command through the runtime's own background-execution mechanism so it survives across turns. `--background` forces background mode.
- Unreachable URL (remote or container): `--host 0.0.0.0 --url-host localhost` (`--url-host` sets the hostname printed in the URL).
- `--idle-timeout-minutes <n>` changes the idle shutdown (default 240).

## The loop

1. **Confirm the server is alive** before mentioning the URL or pushing a screen: `state_dir/server-info` exists and `state_dir/server-stopped` does not. If stopped, rerun `start-server.sh` with the same `--project-dir`; the open tab reconnects by itself.
2. **Write a new HTML file** to `screen_dir` with the file-writing action, not a shell heredoc. Semantic names (`layout.html`, `visual-style.html`); never reuse a name; iterations get suffixes (`layout-v2.html`). The newest file by modification time is served.
3. **End the turn:** repeat the URL, summarize what is on screen in one line ("3 layout options for the homepage"), and ask for feedback in the conversation ("Take a look and tell me what you think; click to select if you like.").
4. **Next turn:** read `state_dir/events` if it exists and merge it with the user's message. The message is primary; events add structure.
5. **Iterate or advance:** if feedback changes the screen, write a new version. Move on only once the current step is settled.
6. **Unload when going back to text-only questions** by pushing a waiting screen, so a resolved choice is not left on display:

   ```html
   <div style="display:flex;align-items:center;justify-content:center;min-height:60vh">
     <p class="subtitle">Continuing in the conversation...</p>
   </div>
   ```

## Writing content fragments

```html
<h2>Which layout works better?</h2>
<p class="subtitle">Consider readability and visual hierarchy</p>

<div class="options">
  <div class="option" data-choice="a" onclick="toggleSelect(this)">
    <div class="letter">A</div>
    <div class="content"><h3>Single column</h3><p>Focused reading</p></div>
  </div>
  <div class="option" data-choice="b" onclick="toggleSelect(this)">
    <div class="letter">B</div>
    <div class="content"><h3>Two column</h3><p>Sidebar navigation</p></div>
  </div>
</div>
```

No `<html>`, CSS, or `<script>` needed.

## CSS classes

| Class | Use |
|-------|-----|
| `.options` > `.option[data-choice]` with `.letter` + `.content` | A/B/C choices; add `data-multiselect` on `.options` for multi-select |
| `.cards` > `.card[data-choice]` with `.card-image` + `.card-body` | Visual design choices |
| `.mockup` > `.mockup-header` + `.mockup-body` | Framed preview |
| `.split` | Side-by-side (two `.mockup` children) |
| `.pros-cons` > `.pros` / `.cons` | Tradeoff lists |
| `.mock-nav`, `.mock-sidebar`, `.mock-content`, `.mock-button`, `.mock-input`, `.placeholder` | Wireframe blocks |
| `h2`, `h3`, `.subtitle`, `.section`, `.label` | Title, section heading, secondary text, content block, small uppercase label |

Clickable elements call `toggleSelect(this)`. Full styles: `scripts/frame-template.html`; client helper: `scripts/helper.js`.

## Browser events

`state_dir/events` holds one JSON object per line and is cleared when a new screen is pushed:

```jsonl
{"type":"click","choice":"a","text":"Option A - Simple Layout","timestamp":1706000101}
{"type":"click","choice":"b","text":"Option B - Hybrid","timestamp":1706000115}
```

The last choice is usually the selection; the click path can reveal hesitation worth asking about. No file means no browser interaction.

## Design tips

- Match fidelity to the question: wireframes for layout, polish only for look-and-feel questions.
- State the question on every page ("Which layout feels more professional?", not "Pick one").
- 2–4 options per screen.
- Use real content when it matters (real images for a photography portfolio); placeholders hide design problems.

## Stopping

```bash
bash scripts/stop-server.sh <session_dir>
```

`session_dir` is the parent of `screen_dir`. Sessions under `--project-dir` keep their files for later reference; `/tmp` sessions are deleted.
