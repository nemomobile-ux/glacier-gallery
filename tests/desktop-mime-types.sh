#!/bin/bash
# GIO (the portal, "gio open") finds the gallery for pictures and videos: the desktop files register exact MIME types,
# because GIO does not match a pattern like image/*. The desktop files go to a private data folder, as the package
# installs them; their program becomes "true", because GIO skips a desktop file whose program is missing.
# Usage: desktop-mime-types.sh SOURCE_DIR WORKDIR BUILD_DIR
set -e
SOURCE=$1
WORKDIR=$2
BUILD=$3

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

# The portal chooser (KDE) shows only icons of the icon theme, not a path: the desktop file that opens files names an
# icon that the package installs into a folder of the hicolor theme
icon=$(sed -n 's/^Icon=//p' "$SOURCE/glacier-gallery-openfile.desktop")
DESTDIR="$WORKDIR/root" cmake --install "$BUILD" > "$WORKDIR/install.log"
found=""
for dir in $(sed -n 's/^Directories=//p' /usr/share/icons/hicolor/index.theme | tr ',' ' '); do
    for file in "$WORKDIR"/root/*/share/icons/hicolor/"$dir/$icon".{png,svg}; do
        if [ -n "$icon" ] && [ -f "$file" ]; then
            found=$file
        fi
    done
done
if [ -n "$found" ]; then
    echo "PASS  icon $icon: ${found#"$WORKDIR/root"}"
else
    echo "FAIL  icon: \"$icon\" from glacier-gallery-openfile.desktop is not in the hicolor theme"
    FAILED=1
fi
# With StartupNotify GIO and the portal pass an XDG activation token, so lipstick activates the started gallery
for desktop in glacier-gallery.desktop glacier-gallery-openfile.desktop; do
    if grep -qx 'StartupNotify=true' "$SOURCE/$desktop"; then
        echo "PASS  StartupNotify $desktop"
    else
        echo "FAIL  StartupNotify: $desktop has no StartupNotify=true"
        FAILED=1
    fi
done
exit $FAILED
