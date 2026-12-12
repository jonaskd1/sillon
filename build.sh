#!/bin/sh
# Compile Sillon et fabrique build/Sillon.app. « ./build.sh install » le copie dans /Applications.
set -e
cd "$(dirname "$0")"
swift build -c release
APP=build/Sillon.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/Sillon "$APP/Contents/MacOS/Sillon"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.jonas.sillon</string>
    <key>CFBundleName</key><string>Sillon</string>
    <key>CFBundleExecutable</key><string>Sillon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSAppleEventsUsageDescription</key><string>Sillon lit le morceau en cours et pilote la lecture dans Spotify.</string>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"
if [ "$1" = "install" ]; then
    osascript -e 'if application id "local.jonas.sillon" is running then tell application id "local.jonas.sillon" to quit' || true
    rm -rf /Applications/Sillon.app
    cp -R "$APP" /Applications/
    echo "Installé dans /Applications/Sillon.app"
else
    echo "Prêt : $APP"
fi
