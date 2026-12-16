#!/bin/bash
set -eu
id=local.classic5.daily
launchctl bootout "gui/$(id -u)/$id" 2>/dev/null || true
p="$HOME/Library/LaunchAgents/$id.plist"
if [[ -f "$p" ]];then mv "$p" "$p.disabled-$(date +%s)";fi
if launchctl print "gui/$(id -u)/$id" >/dev/null 2>&1;then echo "Agent still loaded. Log out and back in.";exit 1;fi
echo "Daily generation disabled. Your audio files were kept."
