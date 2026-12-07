# Project memory note: how to run the app

Shared by `crosscheck:demo` and `crosscheck:ui-review`. Running an app is project-specific; the skills are generic. What Claude learns about running a project is kept in one note per project in Claude Code's persistent memory (auto memory), never in the repository.

## Find how to run the app

First hit wins:

1. what the user named (URL, environment, command);
2. the saved note for this project in your persistent memory;
3. the repository's own instructions and skills: `CLAUDE.md`, `AGENTS.md`, README, and project skills for running, local setup or UI review;
4. the usual start for the stack (`docker compose up -d`, `npm run dev`, …): propose the command and run it only after the user's yes; only a plainly read-only static file server (`python3 -m http.server`) may start without asking;
5. ask the user.

If the app already runs, use it. Start long-running servers in the background. Never run, without asking, a command that migrates a database, resets or seeds data, rebuilds or removes containers, or works against a shared environment. If the saved note no longer works (a command fails, the URL is wrong), say so instead of following it blindly, and continue with the next source.

## Save or update the note

Offer it in the skill's summary or report when the start needed searching, trial or asking, or the saved note was outdated. Save only on a yes. Without a persistent memory, say so and skip it. Never write the note to the repository.

One memory file per project, type `reference`, named like `run-note-<project>`, with a one-line pointer in the memory index. Keep it short and factual.

## What the note holds

For both skills:

- **start command** and where to run it; how to stop it if that is not obvious
- **URL** of the app (host as the user's browser uses it) and environments (local, shared) with their URLs
- **login method**: the user logs in, or a documented secret mechanism by name; never credentials, and never where they are stored beyond a file name the repository documents
- **served code check**: how to tell that the running app shows the current working tree (a command, a build step, an upload), or "serves the working tree directly"
- **database: local or shared**, and how to tell (for example a compose service name or the host setting, read on its own)
- **outgoing traffic**: whether mails, pushes, SMS and external calls are caught locally (mail catcher, sandbox, test mode) or would reach real people
- **browser notes**: headless or visible, a profile another session may lock, certificate quirks

Added by the UI review:

- **read-only database command**, if the project has one (for example a `psql` call with `BEGIN READ ONLY;`), and only for a local database
- **locale and formats** of the app (decimal separator, date format, language)
- **untranslated-key patterns and server error markers** to look for in pages (for example `LANG_`, `{{ key }}`, framework error page titles)
- **test data**: where suitable records come from (fixtures, seed users, a dump), described generically
- **background jobs** (crons, workers, queues): a command documented as safe to run locally, and what it may send
