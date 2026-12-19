#!/usr/bin/env bash
# Installs or updates the plasmoid in the user's own directory (~/.local/share/plasma/plasmoids)
set -euo pipefail
cd "$(dirname "$0")"

ID="hu.procoder.claudeusage"

if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$ID"; then
    kpackagetool6 -t Plasma/Applet -u package
    echo "Updated. Restart plasmashell to see the changes:"
    echo "  systemctl --user restart plasma-plasmashell"
else
    kpackagetool6 -t Plasma/Applet -i package
    echo "Installed. Right-click the panel → Add Widgets… → 'Claude Usage' ('Claude limitek' in Hungarian)"
fi
