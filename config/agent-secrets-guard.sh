#!/bin/bash
# Shared PreToolUse hook for Copilot CLI and Codex. It checks tool arguments
# before the tool runs; matching command text is a best-effort guard, not a
# security boundary against deliberate obfuscation.

client=$1
payload=$(cat)
input=$(printf '%s' "$payload" | jq -r '[.tool_input?, .toolArgs?] | map(if type == "string" then . else tojson end) | join("\n")')

pattern='zshenv|zshrc\.local|OP_SERVICE_ACCOUNT_TOKEN'
pattern+='|(^|[/[:space:]"'\''=<>:])\.env'
pattern+='|(^|[;&|(`[:space:]])op([[:space:]]|$)'

if ! printf '%s' "$input" | grep -qE "$pattern"; then
  exit 0
fi

reason="Blocked: this tool request touches a protected secret file, token, or 1Password CLI"
case "$client" in
  copilot)
    jq -n --arg reason "$reason" '{permissionDecision:"deny", permissionDecisionReason:$reason}'
    ;;
  codex)
    jq -n --arg reason "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse", permissionDecision:"deny", permissionDecisionReason:$reason}}'
    ;;
  *)
    echo "Unknown secrets guard client" >&2
    exit 2
    ;;
esac
