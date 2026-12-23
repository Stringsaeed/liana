#!/usr/bin/env bash
# Puts an app in a disk image with a designed window.
# Usage: make-dmg.sh <App.app> <out.dmg>
#
# Finder does the arranging, so this needs a logged-in session (GitHub's macOS runners have one).
# The first time on a Mac, macOS asks whether your terminal may control Finder.
set -euo pipefail
APP=$1 DMG=$2
cd "$(dirname "$0")/../.."
NAME=$(basename "$APP" .app)
WORK=$(mktemp -d)
MOUNT=
cleanup() {
  [[ -z $MOUNT ]] || hdiutil detach "$MOUNT" -force -quiet || true
  rm -rf "$WORK"
}
trap cleanup EXIT

SIZE=$(($(du -sm "$APP" | cut -f1) + 20))
hdiutil create -volname "$NAME" -size "${SIZE}m" -fs HFS+ -layout SPUD -quiet "$WORK/rw.dmg"
MOUNT=$(hdiutil attach "$WORK/rw.dmg" -readwrite -noverify -noautoopen | sed -n 's|.*\(/Volumes/.*\)$|\1|p' | tail -1)
[[ -d $MOUNT ]] || { echo "error: the disk image didn't mount" >&2; exit 1; }

ditto "$APP" "$MOUNT/$NAME.app"
ln -s /Applications "$MOUNT/Applications"
mkdir "$MOUNT/.background"
cp Design/dmg/background.png "$MOUNT/.background/background.png"

# The positions match the drawing in Scripts/make-dmg-background.swift. The window's height includes
# its title bar. Another mounted image may have the same name, so the volume is found by its path.
arrange() {
  osascript - "$MOUNT" "$NAME.app" <<'APPLESCRIPT'
on run {mountPath, appName}
  set volume_ to (POSIX file mountPath) as alias
  tell application "Finder"
    open volume_
    delay 1
    set w to container window of folder volume_
    set current view of w to icon view
    set toolbar visible of w to false
    set statusbar visible of w to false
    try
      set pathbar visible of w to false
    end try
    set bounds of w to {240, 160, 900, 628}
    set o to icon view options of w
    set arrangement of o to not arranged
    set icon size of o to 128
    set text size of o to 13
    set background picture of o to file ".background:background.png" of folder volume_
    set position of item appName of folder volume_ to {170, 232}
    set position of item "Applications" of folder volume_ to {490, 232}
    update folder volume_ without registering applications
    delay 2
    close w
  end tell
end run
APPLESCRIPT
}
# Finder is sometimes not ready for a volume that has just appeared.
for attempt in 1 2 3; do
  arrange && break
  [[ $attempt != 3 ]] || { echo "error: Finder couldn't arrange the window" >&2; exit 1; }
  sleep 3
done

# Finder writes the layout a moment later.
for _ in {1..20}; do [[ -s $MOUNT/.DS_Store ]] && break; sleep 0.5; done
[[ -s $MOUNT/.DS_Store ]] || { echo "error: the window layout wasn't saved" >&2; exit 1; }
# After Finder is done, because it removes the disk's icon while arranging.
cp "$APP/Contents/Resources/AppIcon.icns" "$MOUNT/.VolumeIcon.icns"
xcrun SetFile -a C "$MOUNT"
rm -rf "$MOUNT/.fseventsd" "$MOUNT/.Trashes"
sync
for _ in {1..10}; do hdiutil detach "$MOUNT" -quiet && MOUNT= && break; sleep 1; done
[[ -z $MOUNT ]] || { echo "error: the disk image is still in use" >&2; exit 1; }

mkdir -p "$(dirname "$DMG")"
hdiutil convert "$WORK/rw.dmg" -format ULFO -o "$DMG" -ov -quiet
echo "Made $DMG"
