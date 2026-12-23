#!/bin/bash
# GIO (the portal, "gio open") finds the gallery for pictures and videos: the desktop files register exact MIME types,
# because GIO does not match a pattern like image/*. The desktop files go to a private data folder, as the package
# installs them; their program becomes "true", because GIO skips a desktop file whose program is missing.
# Usage: desktop-mime-types.sh SOURCE_DIR WORKDIR
set -e
SOURCE=$1
WORKDIR=$2

rm -rf "$WORKDIR"
mkdir -p "$WORKDIR/applications"
for desktop in glacier-gallery.desktop glacier-gallery-openfile.desktop; do
    sed 's|^Exec=/usr/bin/glacier-gallery|Exec=true|' "$SOURCE/$desktop" > "$WORKDIR/applications/$desktop"
done
update-desktop-database "$WORKDIR/applications"

FAILED=0
for type in image/jpeg image/png video/mp4; do
    apps=$(env -i PATH="$PATH" HOME="$WORKDIR" XDG_DATA_HOME="$WORKDIR" XDG_CONFIG_HOME="$WORKDIR/config" \
        gio mime "$type")
    # Only the desktop file that passes the file (%f) may open it; the other one would start an empty gallery
    if echo "$apps" | grep -q 'glacier-gallery-openfile.desktop' && ! echo "$apps" | grep -q 'glacier-gallery.desktop'
    then
        echo "PASS  $type"
    else
        echo "FAIL  $type: $apps"
        FAILED=1
    fi
done

# The portal chooser shows the icon of the desktop file that opens the file: the same one as the app in the launcher
icon=$(grep '^Icon=' "$SOURCE/glacier-gallery.desktop")
if grep -qx "$icon" "$SOURCE/glacier-gallery-openfile.desktop"; then
    echo "PASS  icon"
else
    echo "FAIL  icon: glacier-gallery-openfile.desktop has no $icon"
    FAILED=1
fi
exit $FAILED
