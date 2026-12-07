# UI review pitfalls and per-page checks

Browser handling shared with the demo (finding a browser, login, native dialogs, certificates, screenshots) is in `../../references/browser.md`, relative to the skill's base directory. This file covers what is specific to the UI review.

## Per-page checks

Apply on every visited page, including smoke scenarios:

- **Console:** errors after load and after each action (Playwright MCP: `browser_console_messages`; Claude in Chrome: its console tool). Ignore messages from browser extensions (`chrome-extension://` and the like) and a missing `favicon.ico`.
- **Network:** failed requests the page makes (4xx/5xx, aborted), excluding a missing `favicon.ico` (Playwright MCP: `browser_network_requests`).
- **Server error text in the page:** for the stack in use, for example PHP `Warning:`, `Notice:`, `Deprecated:`, `Fatal error`; Python `Traceback`; Java/.NET `Exception`, `Stack trace`; Node `TypeError`/`ReferenceError` rendered into the page; framework error pages (debug pages, "Whoops", "Internal Server Error"). Add the markers the project memory note lists.
- **Rendering mistakes:** `undefined`, `null`, `NaN`, `[object Object]` or raw template syntax (`{{ … }}`, `{% … %}`, `<%= … %>`) in visible text.
- **Translations:** untranslated keys (patterns from the note, for example `LANG_…`, `lbl_save`, `app.title`), two languages mixed on one page.
- **Formats:** numbers, dates and currencies in the app's locale (from the note; otherwise consistent with the rest of the page). Flag raw timestamps and mixed formats in visible UI.
- **Layout:** overlapping or cut-off elements, empty boxes, misaligned tables, broken icons or images, buttons without labels.

## In-page confirmations

Modal dialogs built into the page (library modals, tooltips with buttons, toasts) are ordinary page elements: click them like any button. Only native dialogs (`alert`, `confirm`, `prompt`, "Leave site?") need the handling in `../../references/browser.md`.

## Forms and session

- Submit only through the real form in the page; never send requests yourself. Many apps carry hidden form or CSRF tokens; a request without them is rejected and may end the session.
- Logged out mid-run usually means a form was submitted twice or a stale page was reused: ask the user to log in again (or use the documented mechanism), reload, repeat the scenario once.
- A scenario that needs another role or user: `manual`, unless the project memory note or the repository documents a safe local way to switch users.

## Popups and opener state

Detail views that open as popups or new tabs: open their URL directly when the scenario allows. When the popup depends on state in the opener (a selection, a filter, a date), set it first and note it in the preconditions. Restore changed opener state at the end of the run.

## Background jobs

Results produced by crons, workers or queues (documents, mails, notifications, imports): the UI step only creates the precondition. Run the job only with a command the repository or the note documents as safe locally; the step is `write` and runs on the whole database, not just the run's records. Read the outcome in the job's log or the UI. Jobs that send outgoing traffic follow the outgoing-traffic rule of the skill.

## Frontend builds

Single-page apps and bundled frontends need their build. An empty mount point, a missing bundle (404 on the main script) or old styles after a style change: `blocked`, not `fail`, until the build is current. Say which build is missing.

## Database scope

- **Shared or unknown:** every `write` scenario is `manual`; say what would enable the full run (a local database, per the note or the repository).
- **Local:** `write` scenarios run after the single data-change question, only on records the run creates or the user named. A local copy of production data can still reach real people through outgoing traffic.
- Others may change data on a shared environment during the run: a precondition that no longer holds makes the scenario `blocked`, not `fail`.
