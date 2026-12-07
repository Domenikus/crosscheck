#!/usr/bin/env bash
# PostToolUse hook (Skill and Bash): shows crosscheck's progress to the user without relying
# on Claude remembering to print it.
# - When crosscheck:workflow is loaded: shows "🔁 Using crosscheck:workflow v<version>" and
#   "▶ crosscheck · Phase 1/12 Design" (systemMessage).
# - While a crosscheck run is active in this session: a phase-starting step (a superpowers
#   skill, crosscheck:ui-review, or a Codex review / fix-check command) shows
#   "▶ crosscheck · Phase N/12 <name>",
#   unless that phase is already on screen.
# - After the Codex review, the final staging check (git diff --cached --stat) shows phase 12,
#   with the phases in between filled in when they did not appear.
# - Phase lines of the earlier 10-phase version ("/10") are still read: their 9 and 10 are
#   today's 11 and 12.
# The messages are kept in the transcript, where the status line reads them.
# Outside a crosscheck run it prints nothing, so superpowers used on its own is unaffected.

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")
transcript=$(jq -r '.transcript_path // empty' <<<"$input")
tool_use_id=$(jq -r '.tool_use_id // empty' <<<"$input")
session_id=$(jq -r '.session_id // empty' <<<"$input")

# The last phase shown, per session, in a state file. Claude Code writes the transcript with a
# delay, so two quick (or parallel) tool calls cannot see each other's messages there; the lock
# serializes the hook calls of one session. Hooks may write files without permission prompts.
state_dir="${TMPDIR:-/tmp}/crosscheck-hook"
state_file="$state_dir/${session_id:-unknown}.phase"
lock_dir="$state_file.lock"
lock() {  # give up waiting after about 2 s and treat the lock as stale
  mkdir -p "$state_dir"
  for _ in $(seq 1 40); do
    mkdir "$lock_dir" 2>/dev/null && { trap 'rmdir "$lock_dir" 2>/dev/null' EXIT; return 0; }
    sleep 0.05
  done
  rm -rf "$lock_dir"; mkdir "$lock_dir" 2>/dev/null; trap 'rmdir "$lock_dir" 2>/dev/null' EXIT
}

emit() {  # $1 = message shown to the user, $2 = context for Claude
  jq -n --arg msg "$1" --arg ctx "$2" \
    '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
  exit 0
}

case "$tool" in
  Skill)
    skill=$(jq -r '.tool_input.skill // empty' <<<"$input")
    if [ "$skill" = "crosscheck:workflow" ]; then
      lock; echo 1 > "$state_file"
      find "$state_dir" -name '*.phase' -mtime +2 -delete 2>/dev/null
      plugin_root="${CLAUDE_PLUGIN_ROOT:-${0%/scripts/*}}"
      version=$(jq -r '.version // "unknown"' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null)
      emit "🔁 Using crosscheck:workflow v$version
▶ crosscheck · Phase 1/12 Design" \
           "crosscheck hook: the user has been shown '🔁 Using crosscheck:workflow v$version' and '▶ crosscheck · Phase 1/12 Design'. Do not repeat these two lines. Further phase starts that the hook detects are shown the same way; print the banners it cannot detect yourself (see Phase display in the skill)."
    fi
    ;;
  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    case "$cmd" in *codex-companion.mjs*|*CODEX_COMPANION*|*"git diff --cached --stat"*|*"crosscheck phase 9:"*) ;; *) exit 0 ;; esac   # phase 9 only as echo, checked below
    ;;
  *) exit 0 ;;
esac

# Only during an active crosscheck run: loaded in this session and not yet ended by the done marker.
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0
lock
# Active run (load without a later done marker), whether the Codex review ran, and the last phase
# line in the transcript (hook messages and Claude's own banners). Tool calls are not counted as
# "shown": the state file below records what the hook really showed.
state=$(jq -R -r --arg cur "$tool_use_id" '
  fromjson? |
  if .type == "assistant" then
    .message.content[]? |
    if .type == "tool_use" and .id == $cur then empty
    elif .type == "tool_use" and .name == "Skill" and .input.skill == "crosscheck:workflow" then "START"
    elif .type == "tool_use" and .name == "Bash" and ((.input.command // "") | test("^\\s*echo\\s+.?crosscheck phase 9: *[Yy]es")) then "UIYES"
    elif .type == "tool_use" and .name == "Bash" and ((.input.command // "") | test("crosscheck phase 6|(CODEX_COMPANION\"?|codex-companion\\.mjs\"?) +(adversarial-)?review")) then "CODEX"
    elif .type == "text" then
      (if (.text | contains("✔ crosscheck · done")) then "DONE" else empty end),
      (.text | [scan("▶ crosscheck · Phase ([0-9]+)/(10|12)")] | last // empty | "SEEN\t" + .[0] + "\t" + .[1])
    else empty end
  elif .type == "attachment" and .attachment.type == "hook_system_message" then
    (.attachment.content // "" | tostring | [scan("▶ crosscheck · Phase ([0-9]+)/(10|12)")] | last // empty | "SEEN\t" + .[0] + "\t" + .[1])
  else empty end' "$transcript" 2>/dev/null \
  | awk -F'\t' '$1=="START"{active=1; codex=0; seen=1; max=1; ui=0} $1=="UIYES"{ui=1} $1=="DONE"{active=0} $1=="CODEX"{codex=1} $1=="SEEN"{seen=($3=="10" && $2>=9) ? $2+2 : $2; if (seen>max) max=seen}
                END{printf "%d\t%d\t%d\t%d\t%d\n", active, codex, seen, max, ui}')
IFS=$'\t' read -r active codex_ran last_seen max_seen ui_yes <<<"$state"
[ "$active" = "1" ] || exit 0
shown=$(cat "$state_file" 2>/dev/null); case "$shown" in ''|*[!0-9]*) shown=0 ;; esac
[ "$shown" -gt "$last_seen" ] && last_seen=$shown   # the transcript may lag behind the state file
[ "$last_seen" -gt "$max_seen" ] && max_seen=$last_seen

phase=""
if [ "$tool" = "Skill" ]; then
  case "$skill" in
    superpowers:brainstorming) phase="1/12 Design" ;;
    superpowers:writing-plans) phase="2/12 Plan" ;;
    superpowers:test-driven-development|superpowers:subagent-driven-development|superpowers:executing-plans)
      [ "$codex_ran" = "1" ] && phase="8/12 Fix + re-verify" || phase="3/12 Implement" ;;
    superpowers:requesting-code-review) phase="4/12 Superpowers review" ;;
    superpowers:receiving-code-review)
      [ "$codex_ran" = "1" ] && phase="7/12 Triage" || phase="4/12 Superpowers review" ;;
    superpowers:verification-before-completion)
      [ "$codex_ran" = "1" ] && phase="8/12 Fix + re-verify" || phase="5/12 Verify" ;;
    crosscheck:ui-review) phase="10/12 UI review" ;;
    superpowers:finishing-a-development-branch) phase="12/12 Finish" ;;
  esac
else
  # Both Codex steps use "task"; their prompts start with "crosscheck phase 6" / "crosscheck phase 11".
  # Check 11 first: the fix-check prompt mentions the earlier review.
  # Phase 9: the skill records its UI-check decision with: echo "crosscheck phase 9: <yes|no>: <reason>"
  if grep -qE "^[[:space:]]*echo[[:space:]]+[\"']?crosscheck phase 9:" <<<"$cmd"; then
    decision=$(sed -n 's/.*crosscheck phase 9: *//p' <<<"$cmd" | head -n 1)
    decision="${decision%"${decision##*[![:space:]]}"}"; decision="${decision%[\"\']}"
    phase="9/12 UI check${decision:+ · $decision}"
    case "$decision" in [Nn]o*)
      reason=$(sed -E 's/^[Nn][Oo][[:space:]]*[:-]?[[:space:]]*//' <<<"$decision")
      also="10/12 UI review · skipped${reason:+ ($reason)}" ;;
    esac
  elif grep -q 'git diff --cached --stat' <<<"$cmd" && ! grep -q 'CODEX_COMPANION\|codex-companion' <<<"$cmd"; then
    [ "$codex_ran" = "1" ] && [ "$last_seen" -lt 12 ] && phase="12/12 Finish"   # final staging check
  elif grep -q 'crosscheck phase 11' <<<"$cmd"; then
    phase="11/12 Codex fix check"
  elif grep -q 'crosscheck phase 6' <<<"$cmd" \
    || grep -qE '(CODEX_COMPANION"?|codex-companion\.mjs"?) +((adversarial-)?review|setup)' <<<"$cmd"; then
    phase="6/12 Codex review"
  elif grep -qE '(CODEX_COMPANION"?|codex-companion\.mjs"?) +task' <<<"$cmd"; then
    phase="11/12 Codex fix check"   # an unmarked task after the review: most likely the fix check
  fi
fi
[ -n "$phase" ] || exit 0
n=${phase%%/*}
[ "$n" = "$last_seen" ] && exit 0   # this phase is already on screen (from the hook or from Claude)
# Never step back (a late hook call, e.g. of a background command), except phase 8 after 11: a second
# fix round. So fixes during the UI review (10) and the demo (12) show no phase line.
[ "$n" -lt "$last_seen" ] && ! { [ "$n" = 8 ] && [ "$last_seen" = 11 ]; } && exit 0

# Phases passed over since the last one on screen: 2 after 1 is a plan condensed into the
# design; 9 (UI check) always runs and 6 ran when Codex reviewed, so neither is "skipped";
# anything else was skipped.
names=("" "Design" "Plan" "Implement" "Superpowers review" "Verify" "Codex review" "Triage" "Fix + re-verify" "UI check" "UI review" "Codex fix check" "Finish")
msg=""
# Fill only phases not shown before in this run (a second fix round 8 -> 11 refills nothing).
if [ "$n" -gt $((max_seen + 1)) ]; then
  for ((i = max_seen + 1; i < n; i++)); do
    # 10 after a phase-9 "yes" ran (for example the repository's own UI-review skill, read as a file)
    if { [ "$i" = 6 ] && [ "$codex_ran" = "1" ]; } || [ "$i" = 9 ] || { [ "$i" = 10 ] && [ "${ui_yes:-0}" = "1" ]; }; then msg+="▶ crosscheck · Phase $i/12 ${names[$i]}"$'\n'; continue; fi
    [ "$i" = 2 ] && [ "$last_seen" = 1 ] && note="condensed" || note="skipped"
    msg+="▶ crosscheck · Phase $i/12 ${names[$i]} · $note"$'\n'
  done
fi
msg+="▶ crosscheck · Phase $phase"
# A "no" in phase 9 also shows phase 10 as skipped, with the reason.
[ -n "${also:-}" ] && { msg+=$'\n'"▶ crosscheck · Phase $also"; n=10; }
echo "$n" > "$state_file"

emit "$msg" \
     "crosscheck hook: the user has been shown: ${msg//$'\n'/ | }. Do not repeat these lines."
