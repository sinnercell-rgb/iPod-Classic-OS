#!/bin/bash
# Read from the external disk only. All writes are to the Mac.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
shopt -s nullglob
devices=()
for f in /Volumes/*/.rockbox/rockbox-info.txt;do
    if grep -qx 'Target: ipodvideo' "$f";then devices+=("${f%/.rockbox/*}");fi
done
[[ ${#devices[@]} = 1 ]] || { echo "Connect exactly one iPod Video with working Rockbox.";exit 1; }
root=${devices[0]}
[[ "$PWD" != /Volumes/* && "$HOME" != /Volumes/* ]] || { echo "Run the extracted package from your internal Mac drive.";exit 1; }
diskutil info -plist "$root" | plutil -extract Internal raw -o - - | grep -Eq '^(0|false)$' || { echo "Cannot confirm external drive.";exit 1; }
[[ -d "$root/iPod_Control" && -f "$root/.rockbox/rockbox.ipod" && ! -L "$root/.rockbox" ]] || { echo "Check iPod_Control and the installed firmware.";exit 1; }
[[ "$(dd if="$root/.rockbox/rockbox.ipod" bs=1 skip=4 count=4 2>/dev/null)" = ipvd ]] || { echo "Firmware ID mismatch.";exit 1; }
[[ ! -e "$root/.rockbox_before_v6RC1" && ! -e "$root/.v6RC1_stage" ]] || { echo "A prior test folder already exists. Keep it and check the guide.";exit 1; }
[[ -z "$(find "$root/.rockbox" -type l -print -quit)" ]] || { echo "Unexpected symlink in firmware.";exit 1; }
shasum -a 256 -c Firmware.sha256 > /dev/null
free=$(df -k "$root" | awk 'END {print $4}')
need=$(du -sk .rockbox | awk '{print $1}')
[[ "$free" =~ ^[0-9]+$ && "$need" =~ ^[0-9]+$ ]] || exit 1
(( free > need + 102400 )) || { echo "Insufficient free space on the player.";exit 1; }
backup=$(mktemp -d "$HOME/Classic6-Backup-XXXXXX")
echo "Reading $root and backing up its existing firmware to $backup"
ditto "$root/.rockbox" "$backup/.rockbox"
diff -qr "$root/.rockbox" "$backup/.rockbox" || { echo "Backup differs. Stop here.";exit 1; }
echo "Firmware backup verified. The iPod is unchanged. Back up your music separately."
open "$backup"
