#!/usr/bin/env bash
# Fetchi installer — plasmoid + systemd user service
set -e

DEST="$HOME/.local/share/plasma/plasmoids/com.monty.fetchi"
SERVICE_DIR="$HOME/.config/systemd/user"

echo "→ Installing Fetchi plasmoid to $DEST"
mkdir -p "$DEST/contents/ui" "$DEST/contents/config" "$DEST/contents/images"
cp metadata.json "$DEST/"
cp contents/ui/main.qml contents/ui/ConfigProfiles.qml contents/ui/ConfigAppearance.qml "$DEST/contents/ui/"
cp contents/config/config.qml "$DEST/contents/config/"
cp contents/images/logo.png "$DEST/contents/images/"

echo "→ Installing systemd user service"
mkdir -p "$SERVICE_DIR"
cp fetchi.service "$SERVICE_DIR/fetchi.service"
systemctl --user daemon-reload
systemctl --user enable --now fetchi
echo "  Service status: $(systemctl --user is-active fetchi)"

echo "→ Restarting plasmashell..."
kquitapp6 plasmashell 2>/dev/null || true
sleep 1
plasmashell --replace &>/dev/null &
disown

echo ""
echo "✓ Done! Right-click your panel → Add Widgets → search 'Fetchi'"
