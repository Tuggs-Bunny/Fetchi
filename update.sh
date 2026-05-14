#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/.local/share/plasma/plasmoids/com.monty.fetchi"

echo "→ Copying updated files..."
cp "$SCRIPT_DIR/metadata.json"         "$DEST/"
cp "$SCRIPT_DIR/contents/ui/main.qml" "$DEST/contents/ui/"

echo "→ Reloading plasmashell..."
kquitapp6 plasmashell 2>/dev/null || true
sleep 1
nohup plasmashell --replace &>/dev/null &
disown

echo "✓ Updated!"
