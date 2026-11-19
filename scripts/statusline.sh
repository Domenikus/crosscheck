#!/usr/bin/env bash
# Status line: <dir> (<git branch>) and, while crosscheck:workflow runs, its current phase.
# The phase is read from the session transcript: the last "▶ crosscheck · Phase ..." banner
# Claude printed, unless a later "✔ crosscheck · done" marker ended the workflow.
# No state files, so no permission prompts.

input=$(cat)
cwd=$(jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")
transcript=$(jq -r '.transcript_path // empty' <<<"$input")

line="${cwd##*/}"
branch=$(git -C "$cwd" branch --show-current 2>/dev/null)
[ -n "$branch" ] && line="$line ($branch)"

if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  # Sources, in transcript order: banners Claude printed, and the phase messages the plugin's
  # PostToolUse hook showed (kept as hook_system_message attachments).
  # The last 400 transcript lines are plenty; fromjson? skips a line still being written.
  last=$(tail -n 400 "$transcript" \
    | jq -R -r 'fromjson? |
        if .type == "assistant" then (.message.content[]? | select(.type == "text") | .text)
        elif .type == "attachment" and .attachment.type == "hook_system_message" then (.attachment.content // "" | tostring)
        else empty end' 2>/dev/null \
    | grep -oE '▶ crosscheck · Phase [^*]+(\*\*)?( · [^*]+)?|✔ crosscheck · done' | tail -n 1 | sed 's/\*\*//g')
  case "$last" in
    "▶ crosscheck · Phase "*)
      last="${last%"${last##*[![:space:]]}"}"   # trim trailing whitespace
      line="$line  $(printf '\033[1;36m%s\033[0m' "$last")" ;;   # bold cyan
  esac
fi

printf '%s' "$line"
