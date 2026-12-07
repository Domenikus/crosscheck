# Browser for the demo and the UI review

Shared by `crosscheck:demo` and `crosscheck:ui-review`. Sections marked **Demo only** or **UI review only** apply to that skill alone.

## Find a working browser tool

Two kinds work. Their tools may be deferred: load them with `ToolSearch` (`select:` with the tool names, or a keyword search for `playwright` / `chrome`). Listed tools can still have no working browser, so always probe:

- **Playwright MCP** (`mcp__playwright__*`): works in every Claude Code client. Probe with `browser_tabs` (action `list`).
- **Claude in Chrome** (`mcp__claude-in-chrome__*`): the `/chrome` integration of the Claude Code CLI, acting in the user's own Chrome. Probe with `tabs_context_mcp`; work in a new tab, not in the user's open tabs.

Use the first whose probe succeeds. If the repository documents its own browser setup, follow it for setup; this file's rules on visibility, credentials and screenshot location still apply. If no browser tool works, or another session holds the browser (for example "Browser is already in use"), say so, give the steps as manual steps, and stop; never close a browser or tab Claude did not open.

## Visible window (Demo only)

The demo is for the user's eyes. A headless Playwright MCP opens no window: `--headless` in its args (read only that server's entry, for example `jq '.mcpServers.playwright.args'`, never a whole MCP config file, which can hold other servers' tokens), `PLAYWRIGHT_MCP_HEADLESS`, a `--config` file, or a machine without a display. Then say so, give the script as manual steps, and stop. After opening the first page, ask whether the user sees the window and wait for the answer before step 1, in both paces, unless they already confirmed it. Do not move or resize their windows; `browser_resize` only when a step needs a size.

## Headless is fine (UI review only)

Claude judges the UI review from what the tools report, so a headless browser works and there is no question about the window.

## Login

On a login page, stop and ask the user to log in in the window, then continue. Never type, read or print credentials, and never open files that hold them. A mechanism that fills them without the values entering the conversation (for example Playwright MCP `--secrets`, documented by the repository or the project memory note) may be used as documented: type the secret's name, check that the tool result shows the substitution, and if it does not, clear the field and ask the user. If the login fails, do not retry: ask the user.

## Native dialogs

`alert`, `confirm`, `prompt` and "Leave site?" block the page.

- **Playwright MCP:** after the click, the tool result reports the open dialog; answer with `browser_handle_dialog` (`accept`, `promptText`) and record its text.
- **Claude in Chrome:** blocked while a dialog is open. If JavaScript can run in the page, stub dialogs before the click (`window.confirm = () => true`, `window.alert = () => {}`, `window.prompt = () => '<value>'`, `window.onbeforeunload = null`), again after every page load and in the frame that shows the dialog; otherwise tell the user which click opens which dialog and what to answer, and wait.
- A call that times out or returns nothing right after a click: assume an open dialog; do not retry blindly.
- Accept a harmless dialog (a notice) and report it. A dialog that confirms deleting, sending or overwriting data: stop and let the user decide, unless the step was approved as a data-changing step. An unexpected dialog: stop and ask.

## Certificate warnings

Accept a self-signed certificate only for a local host (`localhost`, `127.0.0.1`, `*.local`, `*.test`) and say so; for any other host stop and ask.

## Screenshots

Always an absolute path; a bare file name lands in the current working directory, usually the repository (Playwright MCP: `browser_take_screenshot` with the path as `filename`).

- **Demo:** one per step, outside the repository, for example `${TMPDIR:-/tmp}/crosscheck-demo/<repo name>/step<i>.png`.
- **UI review:** into its run folder, `<repo>/.crosscheck/ui-review/<branch>/screenshots/<scenario>-run<N>.png` (excluded from git, see the skill).

If the tool cannot save files, describe what is visible and write `screenshot: -`.

## Between runs

Leave the browser open at the end so the user can look further. A re-run after fixes reloads the page first (the browser may cache CSS and JavaScript).
