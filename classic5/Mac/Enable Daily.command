#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
home="$HOME/Library/Application Support/Classic5"
id=local.classic5.daily
plist="$HOME/Library/LaunchAgents/$id.plist"
domain="gui/$(id -u)"
shopt -s nullglob
targets=()
for f in /Volumes/*/.rockbox/rockbox-info.txt;do
    if grep -qx 'Target: ipodvideo' "$f" && grep -qx 'Version: Classic-5.0-RC3' "$f";then targets+=("${f%/*}");fi
done
[[ ${#targets[@]} = 1 ]] || { echo "Connect exactly one RC3 iPod.";exit 1; }
root=${targets[0]}
[[ ! -L "$root" && ! -L "$root/classic-pair.txt" ]] || exit 1
say -v '?' | grep -E '[[:space:]]en[_-](GB|US)[[:space:]]' || { echo "Install an English voice in macOS first.";exit 1; }
echo "Pair $root and enable local daily generation and USB copies?"
read -r -p "Type PAIR to continue. " confirm
[[ "$confirm" = PAIR ]] || exit 1
mkdir -p "$home/Inbox" "$home/Audio" "$HOME/Library/LaunchAgents"
if [[ ! -e "$home/paired" ]];then uuidgen >"$home/paired";fi
if [[ -e "$root/classic-pair.txt" ]];then cmp -s "$home/paired" "$root/classic-pair.txt" || { echo "Already paired to another Mac.";exit 1; }
else cp "$home/paired" "$root/classic-pair.txt";fi
temp=$(mktemp -d "$home/.setup.XXXXXX")
trap 'rm -rf "$temp"' EXIT
p="$temp/daily.plist"
/usr/bin/plutil -create xml1 "$p"
plutil -insert Label -string "$id" "$p"
plutil -insert ProgramArguments -json '["/bin/bash","script"]' "$p"
plutil -replace ProgramArguments.1 -string "$home/Daily.command" "$p"
plutil -insert StartInterval -integer 300 "$p"
plutil -insert StartOnMount -bool YES "$p"
plutil -insert RunAtLoad -bool YES "$p"
plutil -insert StandardOutPath -string "$home/Daily.log" "$p"
plutil -insert StandardErrorPath -string "$home/Errors.log" "$p"
plutil -lint "$p"
launchctl bootout "$domain/$id" 2>/dev/null || true
cp 'Daily.command' Brief.js '../Sync Weather.command' "$home/"
mv "$p" "$plist"
echo "Generating your first episode. Keep the iPod connected."
/bin/bash "$home/Daily.command" || echo "Check network, permissions and device space. The agent will retry."
launchctl bootstrap "$domain" "$plist"
echo "Enabled. Look in Podcasts. Check Audio and Errors.log here if needed."
open "$home"
