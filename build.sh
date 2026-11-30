#!/bin/zsh
# Builds RussianToggle.app (with its icon) next to this script.
set -e
cd "$(dirname "$0")"
APP=RussianToggle.app
TMP=$(mktemp -d)
rm -rf $APP && mkdir -p $APP/Contents/MacOS $APP/Contents/Resources

swiftc -swift-version 5 -O main.swift Icon.swift -o $APP/Contents/MacOS/RussianToggle

swiftc -swift-version 5 Icon.swift tools/iconset/main.swift -o $TMP/iconset
$TMP/iconset $TMP/AppIcon.iconset
iconutil -c icns $TMP/AppIcon.iconset -o $APP/Contents/Resources/AppIcon.icns
rm -rf $TMP

cat > $APP/Contents/Info.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.russiantoggle</string>
<key>CFBundleName</key><string>RussianToggle</string>
<key>CFBundleDisplayName</key><string>Russian Toggle</string>
<key>CFBundleExecutable</key><string>RussianToggle</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSMinimumSystemVersion</key><string>11.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PL
codesign --force --sign - $APP
echo "Built $APP"
