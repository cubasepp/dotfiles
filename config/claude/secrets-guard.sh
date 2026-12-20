#!/bin/bash
# Claude Code PreToolUse hook for the Bash tool: refuses commands that read
# secret shell files or .env files, or that call the 1Password CLI (`op`).
# Exit code 2 blocks the call and shows the message to Claude.
#
# It only checks the command text: it stops accidents, not a command built to
# hide the path. The matching Read deny rules live in secrets-guard.json.

pattern='zshenv|zshrc\.local|OP_SERVICE_ACCOUNT_TOKEN'
# A .env file at the start of a word or path (.env, .env.local, .envrc),
# but not process.env or Rails.env.
pattern+='|(^|[/[:space:]"'\''=<>:])\.env'
# The op CLI as a command of its own, not "stop" or "git stash pop".
pattern+='|(^|[;&|(`[:space:]])op([[:space:]]|$)'

# Fail closed: without jq the command cannot be checked, so it does not run.
if ! command -v jq >/dev/null 2>&1; then
  echo "Secrets guard cannot run: jq is required" >&2
  exit 2
fi

if ! command=$(jq -r '.tool_input.command // empty'); then
  echo "Secrets guard cannot parse the tool request" >&2
  exit 2
fi

if printf '%s' "$command" | grep -qE "$pattern"; then
  echo "Blocked: this command touches a secret file, a token or the 1Password CLI" >&2
  exit 2
fi
exit 0
