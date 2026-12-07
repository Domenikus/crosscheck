# Browser for the demo

## Find a working browser tool

Two kinds work. Their tools may be deferred: load them with `ToolSearch` (`select:` with the tool names, or a keyword search for `playwright` / `chrome`). Listed tools can still have no working browser, so always probe:

- **Playwright MCP** (`mcp__playwright__*`): works in every Claude Code client. Probe with `browser_tabs` (action `list`).
- **Claude in Chrome** (`mcp__claude-in-chrome__*`): the `/chrome` integration of the Claude Code CLI, acting in the user's own Chrome. Probe with `tabs_context_mcp`; work in a new tab, not in the user's open tabs.

Use the first whose probe succeeds. If the repository documents its own browser setup (for example in a UI-review skill), follow it.

## The window must be visible

The demo is for the user's eyes. A headless Playwright MCP opens no window: `--headless` in its args (read only that server's entry, for example `jq '.mcpServers.playwright.args'`, never a whole MCP config file, which can hold other servers' tokens), `PLAYWRIGHT_MCP_HEADLESS`, a `--config` file, or a machine without a display. Then say so, give the script as manual steps, and stop. After opening the first page, ask whether the user sees the window and wait for the answer before step 1, in both paces, unless they already confirmed it. Do not move or resize their windows; `browser_resize` only when a step needs a size.

## Login

On a login page, stop and ask the user to log in in the window, then continue. Never type, read or print credentials, and never open files that hold them. A repository mechanism that fills them without the values entering the conversation (for example Playwright MCP `--secrets`, documented by the repository) may be used as documented.

## Native dialogs

`alert`, `confirm` and `prompt` block the page. Before a step that opens one, say so in the step block. Accept a harmless one (a notice, a "really leave?") and report it in the `→` line. For a dialog that confirms deleting, sending or overwriting data, stop and let the user decide, also in "all at once" pace. An unexpected dialog: stop and ask.

## Certificate warnings

Accept a self-signed certificate only for a local host (`localhost`, `127.0.0.1`, `*.local`, `*.test`) and say so; for any other host stop and ask.

## Screenshots

One per step, after the action, of what the step's `Expect` line is about. Save them outside the repository, always with an absolute path, for example `${TMPDIR:-/tmp}/crosscheck-demo/<repo name>/step<i>.png` (Playwright MCP: `browser_take_screenshot` with that path as `filename`). A bare file name lands in the current working directory, usually the repository. If the tool cannot save files, describe what is visible in the `→` line and write `screenshot: -` in the findings.

## Between runs

Leave the browser open at the end so the user can look further. Never close a browser or tab Claude did not open; if another session holds the browser (for example "Browser is already in use"), say so, give the script as manual steps, and stop. A re-show after fixes reloads the page first (the browser may cache CSS and JavaScript).
