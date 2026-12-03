#!/usr/bin/env sh

set -eu

if [ "$3" = "1" ]; then
  # Save As: use the native GTK dialog.
  GDK_DEBUG=no-portals GTK_USE_PORTAL=0 \
    zenity --file-selection --save \
    --title="Save As" \
    --filename="$4" >"$5"
else
  # Open/upload: preserve existing Yazi behavior.
  exec /usr/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh "$@"
fi
