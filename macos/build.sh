#!/bin/sh
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo=$(dirname "$here")
out="${COMMANDER_BUILD_DIR:-$HOME/Library/Caches/ZeroFlagLabs/CommanderCompanionBuild}"
mkdir -p "$out"
work=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf "$work"' EXIT
app="$work/Commander Companion.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/Commander.iconset"
cp "$here/agent.sh" "$app/Contents/Resources/agent.sh"
cp "$repo/LICENSE" "$app/Contents/Resources/LICENSE"
cp "$repo/resources/Remote_Desktop_Commander_Launcher.png" "$app/Contents/Resources/Commander.png"
for size in 16 32 128 256 512; do
  /usr/bin/sips -z "$size" "$size" "$app/Contents/Resources/Commander.png" --out "$work/Commander.iconset/icon_$(printf '%sx%s' "$size" "$size").png" >/dev/null
  double=$((size*2))
  /usr/bin/sips -z "$double" "$double" "$app/Contents/Resources/Commander.png" --out "$work/Commander.iconset/icon_$(printf '%sx%s' "$size" "$size")@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns "$work/Commander.iconset" -o "$app/Contents/Resources/Commander.icns"
cp "$here/Info.plist" "$app/Contents/Info.plist"
chmod 700 "$app/Contents/Resources/agent.sh"
/usr/bin/plutil -lint "$app/Contents/Info.plist"
/bin/sh -n "$here/agent.sh"
/usr/bin/swiftc -swift-version 5 -O -target arm64-apple-macosx14.0 -framework AppKit -framework WebKit "$here/Agent.swift" "$here/Usage.swift" "$here/main.swift" -o "$app/Contents/MacOS/CommanderCompanion"
"$app/Contents/MacOS/CommanderCompanion" --self-test
/usr/bin/clang -arch arm64 -mmacosx-version-min=14.0 -Wall -Wextra -Werror -O2 "$here/pty.c" -o "$app/Contents/Resources/agent-pty"
/usr/bin/xattr -cr "$app"
/usr/bin/codesign --force --sign - "$app/Contents/Resources/agent-pty"
/usr/bin/codesign --force --sign - --identifier com.zeroflaglabs.commandercompanion "$app"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$app"
/usr/bin/file "$app/Contents/MacOS/CommanderCompanion"
"$app/Contents/MacOS/CommanderCompanion" --check-agent || echo "No matching official agent detected (normal on disconnected machines)."
dest="$out/Commander Companion.app"
if [ -e "$dest" ]; then mv "$dest" "$work/previous.app"; fi
mv "$app" "$dest"
echo "Built: $dest"
