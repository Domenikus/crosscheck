#!/usr/bin/env bash
# SessionStart hook: tell Claude to use the dominik:dev-workflow skill for all coding tasks.
# Replaces the superpowers using-superpowers injection. The superpowers plugin has no
# opt-out, so this script removes the SessionStart entry from the installed plugin's
# hooks/hooks.json whenever a plugin update brings it back (original kept as hooks.json.orig).

input=$(cat)
session_id=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null)

# Phase files for the status line: drop ones from sessions older than 7 days.
find "$HOME/.claude/dev-workflow" -name 'phase-*' -mtime +7 -delete 2>/dev/null

context='<IMPORTANT>
For every coding task (features, bug fixes, refactorings, any change to code or tests), invoke the Skill "dominik:dev-workflow" BEFORE doing anything else and follow it exactly. It orchestrates the superpowers skills (brainstorming, writing-plans, subagent-driven-development, test-driven-development, requesting-/receiving-code-review, verification-before-completion) and the Codex review.
Not for pure questions, research, reviews of existing work, config or docs-only changes; for those, use other skills only when they clearly match.
</IMPORTANT>'
[ -n "$session_id" ] && context="$context
dev-workflow session id: $session_id"

sp_root=$(jq -r '.plugins["superpowers@claude-plugins-official"][0].installPath // empty' "$HOME/.claude/plugins/installed_plugins.json" 2>/dev/null)
f="$sp_root/hooks/hooks.json"
if [ -n "$sp_root" ] && [ -f "$f" ] && jq -e '.hooks.SessionStart' "$f" >/dev/null 2>&1; then
  tmp="$f.tmp.$$"
  if cp "$f" "$f.orig" && jq 'del(.hooks.SessionStart)' "$f" > "$tmp" && mv "$tmp" "$f"; then
    context="$context
NOTE: A superpowers plugin update had re-enabled its SessionStart hook; it has now been disabled again ($f). If the superpowers using-superpowers skill was also injected into this session, the dominik:dev-workflow instruction above takes precedence. Mention this briefly to Dominik."
  else
    rm -f "$tmp"
    context="$context
NOTE: Could not disable the superpowers SessionStart hook in $f. Tell Dominik."
  fi
fi

jq -n --arg ctx "$context" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $ctx}}'
