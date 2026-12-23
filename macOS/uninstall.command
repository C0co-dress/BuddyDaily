#!/bin/zsh
label=local.buddydaily.agent
launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$label.plist"
echo '已取消定时。可在辅助功能中移除 BuddyDaily，并将以下目录中的小助手与日志移到废纸篓。'
open "$HOME/Library/Application Support/BuddyDaily"
