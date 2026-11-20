#!/usr/bin/env bash
# SessionStart hook: tell Claude to use the crosscheck:workflow skill for all coding tasks
# and pass the plugin version it announces. Runs alongside the superpowers plugin's own
# SessionStart hook (using-superpowers); nothing of superpowers is changed.

context='<IMPORTANT>
For every coding task (features, bug fixes, refactorings, any change to code or tests), invoke the Skill "crosscheck:workflow" BEFORE doing anything else and follow it exactly. It orchestrates the superpowers skills (brainstorming, writing-plans, subagent-driven-development, test-driven-development, requesting-/receiving-code-review, verification-before-completion) and the Codex review.
For coding tasks this takes precedence over the general skill-selection rules of superpowers:using-superpowers: crosscheck:workflow is the process skill that decides which superpowers skill runs when.
Not for pure questions, research, reviews of existing work, config or docs-only changes; for those, use other skills only when they clearly match.
When the user asks to review existing changes (a branch, pull/merge request, diff or the working tree), invoke the Skill "crosscheck:review".
When the user asks to look at, answer or handle review comments on a pull/merge request, invoke the Skill "crosscheck:pr-comments".
</IMPORTANT>'

# Plugin version from plugin.json (single source of truth), announced when the skill starts.
plugin_root="${CLAUDE_PLUGIN_ROOT:-${0%/scripts/*}}"
version=$(jq -r '.version // empty' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null)
[ -n "$version" ] && context="$context
crosscheck version: $version"

jq -n --arg ctx "$context" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}'
