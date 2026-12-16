#!/bin/bash
# Classic OS 6.0 RC2.1. Only the main firmware binary is replaced.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077
cd "$(dirname "$0")"
stop(){ echo "Stopped. $1"; exit 1; }
digest(){ shasum -a 256 "$1" | awk '{print $1}'; }
root=/Volumes/IPOD
rb="$root/.rockbox"
live="$rb/rockbox.ipod"
old=3fe8085bb6f6a078f853781943952120d6a849cda3e41b3ecd747f7b560a100a
new=1dbe1c9f73ebccdd2485ab037585cf457bce500d9b66d381327bee2f9f8ea06a
[[ "$(pwd -P)" != /Volumes/* && "$HOME" != /Volumes/* ]] || stop "Run from the internal Mac drive."
[[ ! -L "$root" && ! -L "$rb" && ! -L "$live" && -f "$live" && -d "$root/iPod_Control" ]] || stop "Mount the iPod as IPOD first."
diskutil info -plist "$root" | plutil -extract Internal raw -o - - | grep -Eq '^(0|false)$' || stop "Cannot verify an external volume."
grep -qx 'Target: ipodvideo' "$rb/rockbox-info.txt" || stop "Wrong device."
[[ -z "$(find "$rb" -type l -print -quit)" ]] || stop "Unexpected symbolic link."
[[ -s "$rb/classic-names.bin" ]] || stop "No Apple title map."
[[ "$(digest "$live")" == "$old" ]] || stop "Only the original RC2 binary can be patched."
[[ "$(digest RC2.1.ipod)" == "$new" ]] || stop "Damaged download."
echo "This replaces only $live after a verified backup. Stop music sync first."
read -r -p "Type APPLY to continue. " answer
[[ "$answer" == APPLY ]] || stop "Cancelled."
backup=$(mktemp -d "$HOME/Classic-RC2-Backup-XXXXXX")
echo "Mac backup folder $backup"
ditto "$rb" "$backup/.rockbox"
diff -qr "$rb" "$backup/.rockbox" || stop "Backup comparison failed."
[[ "$(digest "$backup/.rockbox/rockbox.ipod")" == "$old" ]] || stop "Backup differs."
cp 'Restore RC2.command' "$backup/"
stage=$(mktemp "$rb/rc21-XXXXXX")
trap 'rm -f "$stage"' EXIT
cp RC2.1.ipod "$stage"
sync
[[ "$(digest "$stage")" == "$new" && "$(digest "$live")" == "$old" ]] || stop "Verification failed."
mv -f "$stage" "$live"
trap - EXIT
sync
[[ "$(digest "$live")" == "$new" ]] || stop "Keep connected. Check the disk and manually recover the verified backup before restarting."
echo "RC2.1 verified. Keep $backup for rollback. Eject safely, disconnect and restart."
open "$backup"
