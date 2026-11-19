#!/usr/bin/env bash
# Status line: <dir> (<git branch>) and, while crosscheck:workflow runs, its current phase.
# The skill writes the phase to ~/.claude/state/crosscheck/phase-<session_id>.

input=$(cat)
session_id=$(jq -r '.session_id // empty' <<<"$input")
cwd=$(jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")

line="${cwd##*/}"
branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
[ -n "$branch" ] && line="$line ($branch)"

phase_file="$HOME/.claude/state/crosscheck/phase-$session_id"
if [ -n "$session_id" ] && [ -s "$phase_file" ]; then
  phase=$(head -n 1 "$phase_file")
  # bold cyan marker so the phase stands out
  line="$line  $(printf '\033[1;36m▶ crosscheck · Phase %s\033[0m' "$phase")"
fi

printf '%s' "$line"
