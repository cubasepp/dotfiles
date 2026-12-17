#!/bin/bash
# Shared PreToolUse hook for Copilot CLI and Codex. It checks tool arguments
# before the tool runs; matching command text is a best-effort guard, not a
# security boundary against deliberate obfuscation.

client=$1
if ! command -v jq >/dev/null 2>&1 || ! command -v grep >/dev/null 2>&1; then
  echo "Secrets guard cannot run: jq and grep are required" >&2
  exit 2
fi

payload=$(cat) || exit 2
if ! input=$(printf '%s' "$payload" | jq -r '[.tool_input?, .toolArgs?] | map(if type == "string" then . else tojson end) | join("\n")'); then
  echo "Secrets guard cannot parse the tool request" >&2
  exit 2
fi

pattern='zshenv|zshrc\.local|OP_SERVICE_ACCOUNT_TOKEN'
pattern+='|(^|[/[:space:]"'\''=<>:])\.env'
pattern+='|(^|[;&|("'\''(`[:space:]])op([[:space:]]|$)'

if printf '%s' "$input" | grep -qE "$pattern"; then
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
fi
