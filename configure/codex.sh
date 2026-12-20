#!/bin/bash

# Merge a user-level Codex PreToolUse hook.
if ! command -v jq >/dev/null 2>&1; then
  echo "Skip codex: jq is not installed"
else
  CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
  SETTINGS="$CODEX_DIR/hooks.json"
  GUARD="$HOME/.local/share/cubasepp/config/codex/secrets-guard.json"
  SCRIPT="$HOME/.local/share/cubasepp/config/agent-secrets-guard.sh"

  mkdir -p "$CODEX_DIR/hooks"
  cp "$SCRIPT" "$CODEX_DIR/hooks/secrets-guard.sh"
  [ -s "$SETTINGS" ] || echo '{}' >"$SETTINGS"

  if merged=$(jq -s '
    .[0] as $cur | .[1] as $guard
    | $cur
    | .hooks.PreToolUse = ((($cur.hooks.PreToolUse // []) + $guard.hooks.PreToolUse)
        | unique_by(.matcher, [.hooks[].command]))
  ' "$SETTINGS" "$GUARD"); then
    tmp=$(mktemp "$CODEX_DIR/hooks.json.XXXXXX")
    printf '%s\n' "$merged" >"$tmp" && mv "$tmp" "$SETTINGS"
  else
    echo "Skip codex: $SETTINGS is invalid JSON; it was left unchanged"
  fi
fi
