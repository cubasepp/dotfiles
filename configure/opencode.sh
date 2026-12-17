#!/bin/bash

# Merge secret access restrictions into OpenCode's global config.
if ! command -v jq >/dev/null 2>&1; then
  echo "Skip opencode: jq is not installed"
else
  OPENCODE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
  SETTINGS="$OPENCODE_DIR/opencode.json"
  GUARD="$HOME/.local/share/cubasepp/config/opencode/secrets-guard.json"

  mkdir -p "$OPENCODE_DIR"
  [ -s "$SETTINGS" ] || echo '{}' >"$SETTINGS"

  if merged=$(jq -s '
    .[0] as $cur | .[1] as $guard
    | $cur
    | .permissions = ((($cur.permissions // []) + $guard.permissions) | unique)
  ' "$SETTINGS" "$GUARD"); then
    tmp=$(mktemp "$OPENCODE_DIR/opencode.json.XXXXXX")
    printf '%s\n' "$merged" >"$tmp" && mv "$tmp" "$SETTINGS"
  else
    echo "Skip opencode: $SETTINGS is not valid JSON; it was left unchanged"
  fi
fi
