#!/usr/bin/env bash
# SessionStart hook: tell Claude to use the crosscheck:workflow skill for all coding tasks
# and pass the plugin version it announces. Runs alongside the superpowers plugin's own
# SessionStart hook (using-superpowers); nothing of superpowers is changed.

context='<IMPORTANT>
For every coding task (any change to code or tests), invoke the Skill "crosscheck:workflow" BEFORE doing anything else and follow it exactly. For coding tasks it takes precedence over the skill-selection rules of superpowers:using-superpowers: it decides which superpowers skill runs when.
Not for questions, research, config or docs-only changes.
Reviewing existing changes (branch, pull/merge request, diff, working tree): invoke the Skill "crosscheck:review". A UI review (testing or clicking through a change in the browser, or re-running a UI review) is not this: invoke the Skill "crosscheck:ui-review".
Answering or handling review comments on a pull/merge request: invoke the Skill "crosscheck:pr-comments".
Showing a change in the running app so the user can check it (demo, "show me in the browser"): invoke the Skill "crosscheck:demo".
</IMPORTANT>'

# Plugin version from plugin.json (single source of truth), announced when the skill starts.
plugin_root="${CLAUDE_PLUGIN_ROOT:-${0%/scripts/*}}"
version=$(jq -r '.version // empty' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null)
[ -n "$version" ] && context="$context
crosscheck version: $version"

jq -n --arg ctx "$context" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}'
