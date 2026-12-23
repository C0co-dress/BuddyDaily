#!/bin/zsh
set -eu
cd "${0:A:h}"
base="$HOME/Library/Application Support/BuddyDaily"
label=local.buddydaily.agent
domain=gui/$(id -u)
plist="$HOME/Library/LaunchAgents/$label.plist"
mkdir -p "$base" "$HOME/Library/LaunchAgents"
launchctl bootout "$domain/$label" 2>/dev/null || true
ditto BuddyDaily.app "$base/BuddyDaily.app"
exe="$base/BuddyDaily.app/Contents/MacOS/BuddyDaily"
codesign --verify --strict "$base/BuddyDaily.app"
cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Label</key><string>$label</string>
<key>ProgramArguments</key><array><string>$exe</string></array>
<key>StartCalendarInterval</key><dict><key>Hour</key><integer>9</integer><key>Minute</key><integer>0</integer></dict>
<key>RunAtLoad</key><true/>
</dict></plist>
PLIST
plutil -lint "$plist"
echo '请在系统设置 → 隐私与安全性 → 辅助功能中打开 BuddyDaily。若没有此项，按 + 添加弹出的 Finder 中的小助手。'
open -R "$base/BuddyDaily.app"
open -W "$base/BuddyDaily.app" --args --setup
read 'answer?开启后按回车，启用每天 9 点领取。'
launchctl bootstrap "$domain" "$plist"
launchctl print "$domain/$label" >/dev/null
echo "已注册。运行结果在 $base/status.log"
