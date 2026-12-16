#!/bin/zsh
# Builds and installs LTAutoSwitch as a login agent. Uninstall: ./install.sh --uninstall
set -euo pipefail
cd "${0:A:h}"
ID=local.lt-autoswitch
APP="$HOME/Applications/LTAutoSwitch.app"
PLIST="$HOME/Library/LaunchAgents/$ID.plist"
launchctl bootout "gui/$UID/$ID" 2>/dev/null || true
if [[ "${1:-}" == --uninstall ]]; then rm -rf "$APP" "$PLIST"; echo "Removed."; exit; fi

mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents"
swiftc -O main.swift -o "$APP/Contents/MacOS/LTAutoSwitch"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$ID</string>
<key>CFBundleName</key><string>LTAutoSwitch</string>
<key>CFBundleExecutable</key><string>LTAutoSwitch</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
codesign --force --sign - "$APP"
# Ad-hoc signature changes on rebuild, so drop any stale permission entry.
tccutil reset ListenEvent "$ID" >/dev/null 2>&1 || true
cat > "$PLIST" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$ID</string>
<key>ProgramArguments</key><array><string>$APP/Contents/MacOS/LTAutoSwitch</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>LimitLoadToSessionType</key><string>Aqua</string>
<key>StandardErrorPath</key><string>$HOME/Library/Logs/lt-autoswitch.log</string>
</dict></plist>
P
launchctl bootstrap "gui/$UID" "$PLIST"
echo "Installed. Turn on LTAutoSwitch in System Settings > Privacy & Security > Input Monitoring."
echo "Log: ~/Library/Logs/lt-autoswitch.log"
