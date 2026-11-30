#!/bin/zsh
# Builds the app, copies it to ~/Applications and starts it at every login.
set -e
cd "$(dirname "$0")"
./build.sh
APP=~/Applications/RussianToggle.app
AGENT=~/Library/LaunchAgents/local.russiantoggle.plist

pkill -x RussianToggle 2>/dev/null || true
mkdir -p ~/Applications ~/Library/LaunchAgents
rm -rf $APP && cp -R RussianToggle.app $APP
touch $APP   # refresh Finder's icon cache

cat > $AGENT <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>local.russiantoggle</string>
<key>ProgramArguments</key><array><string>$APP/Contents/MacOS/RussianToggle</string></array>
<key>RunAtLoad</key><true/>
</dict></plist>
PL
launchctl bootout gui/$(id -u)/local.russiantoggle 2>/dev/null || true
launchctl bootstrap gui/$(id -u) $AGENT
echo "Installed; RussianToggle now runs at login"
