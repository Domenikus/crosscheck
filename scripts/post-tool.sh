#!/usr/bin/env bash
# PostToolUse hook (Skill and Bash): shows crosscheck's progress to the user without relying
# on Claude remembering to print it.
# - When crosscheck:workflow is loaded: shows "🔁 Using crosscheck:workflow v<version>" and
#   "▶ crosscheck · Phase 1/10 Design" (systemMessage).
# - While a crosscheck run is active in this session: a phase-starting step (a superpowers
#   skill, or a Codex review / fix-check command) shows "▶ crosscheck · Phase N/10 <name>",
#   unless that phase is already on screen.
# - After the Codex review, the final staging check (git diff --cached --stat) shows phase 10,
#   with phases 7-9 as skipped when they did not appear.
# The messages are kept in the transcript, where the status line reads them.
# Outside a crosscheck run it prints nothing, so superpowers used on its own is unaffected.

input=$(cat)
tool=$(jq -r '.tool_name // empty' <<<"$input")
transcript=$(jq -r '.transcript_path // empty' <<<"$input")
tool_use_id=$(jq -r '.tool_use_id // empty' <<<"$input")

emit() {  # $1 = message shown to the user, $2 = context for Claude
  jq -n --arg msg "$1" --arg ctx "$2" \
    '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
  exit 0
}

case "$tool" in
  Skill)
    skill=$(jq -r '.tool_input.skill // empty' <<<"$input")
    if [ "$skill" = "crosscheck:workflow" ]; then
      plugin_root="${CLAUDE_PLUGIN_ROOT:-${0%/scripts/*}}"
      version=$(jq -r '.version // "unknown"' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null)
      emit "🔁 Using crosscheck:workflow v$version
▶ crosscheck · Phase 1/10 Design" \
           "crosscheck hook: the user has been shown '🔁 Using crosscheck:workflow v$version' and '▶ crosscheck · Phase 1/10 Design'. Do not repeat these two lines. Further phase starts that the hook detects are shown the same way; print the banners it cannot detect yourself (see Phase tracking in the skill)."
    fi
    ;;
  Bash)
    cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
    case "$cmd" in *codex-companion.mjs*|*CODEX_COMPANION*|*"git diff --cached --stat"*) ;; *) exit 0 ;; esac
    ;;
  *) exit 0 ;;
esac

# Only during an active crosscheck run: loaded in this session and not yet ended by the done marker.
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0
# Earlier steps count as "on screen" too: Claude Code may write the hook's own messages to the
# transcript later than the next tool call, so the tool calls themselves are the reliable record.
state=$(jq -R -r --arg cur "$tool_use_id" '
  fromjson? |
  if .type == "assistant" then
    .message.content[]? |
    if .type == "tool_use" and .id == $cur then empty
    elif .type == "tool_use" and .name == "Skill" then
      (if .input.skill == "crosscheck:workflow" then "START" else "SKILL\t" + (.input.skill // "") end)
    elif .type == "tool_use" and .name == "Bash" then
      (.input.command // "") as $c
      | if ($c | test("crosscheck phase 9")) then "SEEN\t9"
        elif ($c | test("crosscheck phase 6|(CODEX_COMPANION\"?|codex-companion\\.mjs\"?) +(adversarial-)?review")) then "CODEX"
        elif ($c | test("(CODEX_COMPANION\"?|codex-companion\\.mjs\"?) +setup")) then "SEEN\t6"
        else empty end
    elif .type == "text" then
      (if (.text | contains("✔ crosscheck · done")) then "DONE" else empty end),
      (.text | [scan("▶ crosscheck · Phase ([0-9]+)/10")] | last // empty | "SEEN\t" + .[0])
    else empty end
  elif .type == "attachment" and .attachment.type == "hook_system_message" then
    (.attachment.content // "" | tostring | [scan("▶ crosscheck · Phase ([0-9]+)/10")] | last // empty | "SEEN\t" + .[0])
  else empty end' "$transcript" 2>/dev/null \
  | awk -F'\t' '
      function skillphase(s) {
        if (s == "superpowers:brainstorming") return 1
        if (s == "superpowers:writing-plans") return 2
        if (s ~ /^superpowers:(test-driven-development|subagent-driven-development|executing-plans)$/) return codex ? 8 : 3
        if (s == "superpowers:requesting-code-review") return 4
        if (s == "superpowers:receiving-code-review") return codex ? 7 : 4
        if (s == "superpowers:verification-before-completion") return codex ? 8 : 5
        if (s == "superpowers:finishing-a-development-branch") return 10
        return 0
      }
      $1=="START"{active=1; codex=0; seen=1}
      $1=="DONE"{active=0}
      $1=="CODEX"{codex=1; seen=6}
      $1=="SEEN"{seen=$2}
      $1=="SKILL"{p=skillphase($2); if (p) seen=p}
      END{printf "%d\t%d\t%d\n", active, codex, seen}')
IFS=$'\t' read -r active codex_ran last_seen <<<"$state"
[ "$active" = "1" ] || exit 0

phase=""
if [ "$tool" = "Skill" ]; then
  case "$skill" in
    superpowers:brainstorming) phase="1/10 Design" ;;
    superpowers:writing-plans) phase="2/10 Plan" ;;
    superpowers:test-driven-development|superpowers:subagent-driven-development|superpowers:executing-plans)
      [ "$codex_ran" = "1" ] && phase="8/10 Fix + re-verify" || phase="3/10 Implement" ;;
    superpowers:requesting-code-review) phase="4/10 Superpowers review" ;;
    superpowers:receiving-code-review)
      [ "$codex_ran" = "1" ] && phase="7/10 Triage" || phase="4/10 Superpowers review" ;;
    superpowers:verification-before-completion)
      [ "$codex_ran" = "1" ] && phase="8/10 Fix + re-verify" || phase="5/10 Verify" ;;
    superpowers:finishing-a-development-branch) phase="10/10 Finish" ;;
  esac
else
  # Both Codex steps use "task"; their prompts start with "crosscheck phase 6" / "crosscheck phase 9".
  # Check 9 first: the fix-check prompt mentions the earlier review.
  if grep -q 'git diff --cached --stat' <<<"$cmd" && ! grep -q 'CODEX_COMPANION\|codex-companion' <<<"$cmd"; then
    [ "$codex_ran" = "1" ] && [ "$last_seen" -lt 10 ] && phase="10/10 Finish"   # final staging check
  elif grep -q 'crosscheck phase 9' <<<"$cmd"; then
    phase="9/10 Codex fix check"
  elif grep -q 'crosscheck phase 6' <<<"$cmd" \
    || grep -qE '(CODEX_COMPANION"?|codex-companion\.mjs"?) +((adversarial-)?review|setup)' <<<"$cmd"; then
    phase="6/10 Codex review"
  elif grep -qE '(CODEX_COMPANION"?|codex-companion\.mjs"?) +task' <<<"$cmd"; then
    phase="9/10 Codex fix check"   # an unmarked task after the review: most likely the fix check
  fi
fi
[ -n "$phase" ] || exit 0
n=${phase%%/*}
[ "$n" = "$last_seen" ] && exit 0   # this phase is already on screen (from the hook or from Claude)

# Phases passed over since the last one on screen: 2 after 1 is a plan condensed into the
# design, anything else was skipped.
names=("" "Design" "Plan" "Implement" "Superpowers review" "Verify" "Codex review" "Triage" "Fix + re-verify" "Codex fix check" "Finish")
msg=""
if [ "$n" -gt $((last_seen + 1)) ]; then
  for ((i = last_seen + 1; i < n; i++)); do
    [ "$i" = 2 ] && [ "$last_seen" = 1 ] && note="condensed" || note="skipped"
    msg+="▶ crosscheck · Phase $i/10 ${names[$i]} · $note"$'\n'
  done
fi
msg+="▶ crosscheck · Phase $phase"

emit "$msg" \
     "crosscheck hook: the user has been shown: ${msg//$'\n'/ | }. Do not repeat these lines."
