#!/bin/zsh
# Stops RussianToggle and removes it from login items and ~/Applications.
launchctl bootout gui/$(id -u)/local.russiantoggle 2>/dev/null
pkill -x RussianToggle 2>/dev/null
rm -f ~/Library/LaunchAgents/local.russiantoggle.plist
rm -rf ~/Applications/RussianToggle.app
echo "Uninstalled"
