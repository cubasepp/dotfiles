#!/bin/bash

# Install a user-level Copilot CLI PreToolUse hook.
if ! command -v jq >/dev/null 2>&1; then
  echo "Skip copilot: jq is not installed"
else
  COPILOT_HOOKS="${COPILOT_HOME:-$HOME/.copilot}/hooks"
  SOURCE="$HOME/.local/share/cubasepp/config/copilot/secrets-guard.json"
  SCRIPT="$HOME/.local/share/cubasepp/config/agent-secrets-guard.sh"

  mkdir -p "$COPILOT_HOOKS"
  cp "$SCRIPT" "$COPILOT_HOOKS/secrets-guard.sh"
  cp "$SOURCE" "$COPILOT_HOOKS/secrets-guard.json"
fi
