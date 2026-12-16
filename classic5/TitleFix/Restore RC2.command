#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cd "$(dirname "$0")"
rb=/Volumes/IPOD/.rockbox
old=3fe8085bb6f6a078f853781943952120d6a849cda3e41b3ecd747f7b560a100a
new=1dbe1c9f73ebccdd2485ab037585cf457bce500d9b66d381327bee2f9f8ea06a
digest(){ shasum -a 256 "$1" | awk '{print $1}'; }
[[ -f .rockbox/rockbox.ipod && "$(digest .rockbox/rockbox.ipod)" == "$old" ]] || { echo "Run the restore copy inside the verified Mac backup.";exit 1; }
[[ ! -L "$rb" && ! -L "$rb/rockbox.ipod" && -d /Volumes/IPOD/iPod_Control ]] || exit 1
diskutil info -plist /Volumes/IPOD | plutil -extract Internal raw -o - - | grep -Eq '^(0|false)$' || exit 1
grep -qx 'Target: ipodvideo' "$rb/rockbox-info.txt" || exit 1
[[ "$(digest "$rb/rockbox.ipod")" == "$new" ]] || { echo "Expected verified RC2.1. No automatic changes.";exit 1; }
read -r -p "Type RESTORE to return to the original RC2 firmware. " answer
[[ "$answer" == RESTORE ]] || exit 1
stage=$(mktemp "$rb/rc20-XXXXXX")
trap 'rm -f "$stage"' EXIT
cp .rockbox/rockbox.ipod "$stage"
[[ "$(digest "$stage")" == "$old" ]] || exit 1
mv -f "$stage" "$rb/rockbox.ipod"
trap - EXIT
sync
[[ "$(digest "$rb/rockbox.ipod")" == "$old" ]] || exit 1
echo "RC2 restored. Eject safely and restart."
