#!/bin/bash

# Keep Claude Code away from secrets: deny rules plus a Bash hook, merged into
# ~/.claude/settings.json. Only these entries are added; every other setting on
# the machine (model, status line, other hooks) stays as it is. Re-running is a
# no-op.
if ! [ -x "$(command -v jq)" ]; then
  echo "Skip claude: jq is not installed"
else
  CLAUDE_DIR="$HOME/.claude"
  SETTINGS="$CLAUDE_DIR/settings.json"
  GUARD="$HOME/.local/share/cubasepp/config/claude/secrets-guard.json"

  mkdir -p "$CLAUDE_DIR/hooks"
  cp "$HOME/.local/share/cubasepp/config/claude/secrets-guard.sh" "$CLAUDE_DIR/hooks/secrets-guard.sh"

  [ -s "$SETTINGS" ] || echo '{}' >"$SETTINGS"

  if merged=$(jq -s '
    .[0] as $cur | .[1] as $guard
    | $cur
    | .permissions.deny = ((($cur.permissions.deny // []) + $guard.permissions.deny) | unique)
    | .hooks.PreToolUse = ((($cur.hooks.PreToolUse // []) + $guard.hooks.PreToolUse)
        | unique_by(.matcher, [.hooks[].command]))
  ' "$SETTINGS" "$GUARD"); then
    tmp=$(mktemp "$CLAUDE_DIR/settings.json.XXXXXX")
    printf '%s\n' "$merged" >"$tmp" && mv "$tmp" "$SETTINGS"
  else
    echo "Skip claude: $SETTINGS is not valid JSON; it was left unchanged"
  fi
fi
