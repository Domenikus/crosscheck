---
name: demo
description: Use when the user wants to see a change working in the running app and check it themselves (demo, show me, walk me through it in the browser) - Claude drives a visible browser step by step and the user gives the verdict for each step. A manual acceptance check, not an automated test.
---

# Crosscheck Demo

Show the user the change in the running app, in a browser window they can see, so they can check with their own eyes that it was implemented correctly. Start your first message with `🔁 Using crosscheck:demo v<version>` (version from the `crosscheck version:` session line).

## Ground rules

- **The user judges.** Claude never marks a step ok, never summarizes "everything works", and never counts anything but the user's answer as a verdict.
- **Show, don't fix.** No code changes during the demo. Inside `crosscheck:workflow` the findings go back to its phase 10; standalone they are only reported.
- **Credentials:** never read, type or print them. The user logs in in the window, unless the repository documents a mechanism that keeps the values out of the conversation.
- **Jira and Confluence** only through the claude.ai Atlassian connector, read-only.
- **Data:** a step may create or change data only on a local database. Tell local from shared by the repository docs or the compose service names, or by reading only the host setting (for example `grep -E '^DB_HOST=' .env`), never a whole env file; when unsure, ask. Mark what a step creates with `DEMO_` (name or free-text field) and keep a list. On a shared database, production, or when unsure where the data goes: do not run the step; describe it for the user to do, or skip it.
- **Outgoing traffic:** a step that sends mails, pushes or SMS, or calls external services, runs only if the repository says such traffic is caught locally (a mail catcher, a sandbox or test mode). Otherwise describe it for the user, or skip it: a local copy of production data can still reach real people.
- Never name yourself or an AI tool in anything left in the app or repository.

## 1. Demo script

Find what the change is supposed to do, first source that exists:

1. **The Jira story**, when a key or link is known (user, branch name, PR): `getJiraIssue` (description, acceptance criteria), `listJiraIssueComments` (clarifications, the `Decisions for <KEY>` comment), linked Confluence specs.
2. **The task** as the user or the workflow stated it.
3. **The change itself** (`git diff` against the base branch plus uncommitted changes), only when nothing else says what it should do. Say so: the demo then shows what was built, not what was asked.

Write the steps from what the change should do, not from what the code does, so the demo can show a gap. **Present the new functionality as a whole:** the complete happy path of every new or changed feature and every acceptance criterion the UI can show, as many steps as that takes (group them by feature when there are many). Error messages and edge cases are not required: add those the story explicitly asks for, and list the others under the script as optional steps the user can add. Each step: a title, `I do` (the actions) and `Expect` (what the user should see). Leave out what the UI cannot show, and say so.

Show the script and ask, in one message:

- changes to the steps (add, drop, reorder), and
- the pace: **step by step** (Claude waits for the verdict after each step; recommended for the first demo of a change) or **all at once** (Claude runs every step, then asks for all verdicts together).

Start only after the user's go. Apply their changes first. If they say go without a pace, use step by step.

## 2. Start the app

Find how the app runs, first hit wins:

1. what the user named (URL, environment, command);
2. a saved run note for this project in your persistent memory (see "Remember how to run it");
3. the repository's own instructions and skills: `CLAUDE.md`, `AGENTS.md`, README, and project skills for running, local setup or UI review;
4. the usual start for the stack (`docker compose up -d`, `npm run dev`, …): propose the command and run it only after the user's yes; only a plainly read-only static file server (`python3 -m http.server`) may start without asking;
5. ask the user.

If it already runs, use it. Start long-running servers in the background. Never run, without asking, a command that migrates a database, resets or seeds data, rebuilds or removes containers, or works against a shared environment.

**Served code.** The app must show the current working tree. If the repository says how to check that (a served-copy or build check), do it. Otherwise say once: `served copy unverified`, and keep in mind that a `not ok` may come from an old build or a missing upload. Check that the needed migrations and frontend builds are in place when the repository says how. Repeat these checks before every re-show after fixes.

**Remember how to run it.** When the start needed searching, trial or asking, or a saved run note no longer worked (say so, do not follow it blindly), offer in the summary to save or update one run note for this project in your persistent memory (Claude Code's auto memory, one memory file, type `reference`). Only on a yes; without a persistent memory, say so and skip it. The note holds: start command and where to run it, app URL, login method (never credentials or where they are stored beyond a file name the repository documents), how to check that the served code is current, whether the database is local or shared, whether outgoing mails, pushes or calls are caught, and browser notes (for example a headless or locked browser). Never write it to the repository.

## 3. Browser

Read `references/browser.md` in this skill's folder: it says how to find a working browser tool, keep the window visible, handle the login, dialogs and screenshots.

The user must see the window. If no browser tool works, or only an invisible (headless) one: say so, give the script as manual steps, and stop.

## 4. Steps

For every step, print this block, act in the browser, take a screenshot, then fill in the `→` line:

```
Step <i>/<n> · <title>
I do:   <actions>
Expect: <what the user should see>
→ <what happened, one line>
Your verdict? ok / not ok, because …
```

- **Step by step:** after each step, end the message and wait. Nothing happens in the browser until the user answers.
- **All at once:** leave out the `Your verdict?` line, go on to the next step, and after the last one ask for all verdicts in one message (`<step>: ok / not ok, because …`).
- **In both paces, stop and ask** at a login page, an error page, an unexpected native dialog, or a certificate warning for a host that is not local (`references/browser.md`); do not work around them.
- **An answer that is not a verdict** (a question, "wait", "hmm", "show me again") counts as neither ok nor not ok: answer it, redo the step, or wait, then ask for the verdict again. "let me look" means: do nothing until they answer. In all-at-once pace, ask again for every step left without a verdict.
- The `→` line reports what is on screen, without judging it ("the count shows 1", not "works").

## 5. Summary

After the last verdict:

| Step | Verdict | User's comment |
|---|---|---|

Then:

- **Findings:** every `not ok`, with the step, the URL, what the user expected and saw, and the screenshot path.
- **Data:** the `DEMO_` records created; ask before deleting them.
- **Not shown:** steps skipped or handed to the user, and why; `served copy unverified` if it applies.
- **Run note:** the offer to save or update it, when "Remember how to run it" applies.

Standalone, end here: the user decides what to do with the findings. Inside `crosscheck:workflow`, hand the findings back to its phase 10. A re-show after fixes runs only the failed steps, in the pace the user picked unless they say otherwise.
