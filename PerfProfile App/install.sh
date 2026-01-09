#!/usr/bin/env bash
# =============================================================================
# PerfProfiles Plasma Widget Installer
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WIDGET_DIR="${HOME}/.local/share/plasma/plasmoids/org.kde.plasma.perfprofiles"

echo ""
echo "=== PerfProfiles Plasma Widget Installer ==="
echo ""

# Check if the shell scripts exist
SCRIPTS_DIR="${HOME}/.config/eww/perfprofiles/scripts"
if [[ ! -d "$SCRIPTS_DIR" ]]; then
    echo "[WARN] Profile scripts not found at $SCRIPTS_DIR"
    echo "       Make sure you have the eww perfprofiles scripts installed."
    echo "       The widget will install but buttons won't work without scripts."
    echo ""
fi

# Remove old installation
if [[ -d "$WIDGET_DIR" ]]; then
    echo "Removing previous installation..."
    rm -rf "$WIDGET_DIR"
fi

# Create widget directory
echo "Installing widget..."
mkdir -p "$WIDGET_DIR"

# Copy widget files
cp -r "$SCRIPT_DIR/perfprofiles/"* "$WIDGET_DIR/"

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Widget installed to: $WIDGET_DIR"
echo ""
echo "To add the widget:"
echo "  1. Right-click on your desktop"
echo "  2. Select 'Enter Edit Mode' or 'Add Widgets'"
echo "  3. Search for 'PerfProfiles'"
echo "  4. Drag it to your desktop"
echo ""
echo "Or restart plasmashell:"
echo "  plasmashell --replace &"
echo ""
