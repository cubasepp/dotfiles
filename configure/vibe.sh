#!/bin/bash

# Mistral Vibe hooks that report Vibe's state to Herdr (agent list, sidebar,
# notifications, session restore). They do nothing outside a Herdr pane.
if ! [ -x "$(command -v vibe)" ]; then
  echo "Skip vibe"
else
  VIBE_DIR="$HOME/.vibe"
  mkdir -p "$VIBE_DIR/hooks"

  cp "$HOME/.local/share/cubasepp/config/vibe/hooks/herdr-report.py" "$VIBE_DIR/hooks/herdr-report.py"

  # hooks.toml can hold other hooks too: only replace it when it is ours or absent.
  if [ -f "$VIBE_DIR/hooks.toml" ] && ! grep -q "cubasepp:" "$VIBE_DIR/hooks.toml"; then
    echo "Skip ~/.vibe/hooks.toml: it exists and is not managed by cubasepp."
    echo "  Merge config/vibe/hooks.toml into it by hand."
  else
    cp "$HOME/.local/share/cubasepp/config/vibe/hooks.toml" "$VIBE_DIR/hooks.toml"
  fi

  unset VIBE_DIR
fi
