#!/bin/bash
# Keep the connected device read-only. Build a private Mac staging folder.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
umask 077
cd "$(dirname "$0")/.."
[[ "$(pwd -P)" != /Volumes/* && "$HOME" != /Volumes/* ]] || { echo "Extract on the internal Mac drive first.";exit 1; }
shasum -a 256 -c Firmware.sha256 >/dev/null
shopt -s nullglob
dbs=()
for f in /Volumes/*/iPod_Control/iTunes/iTunesDB; do
    root=${f%/iPod_Control/*}
    if [[ -f "$f" && ! -L "$f" && -d "$root/iPod_Control/Music" ]] &&
       grep -qx 'Target: ipodvideo' "$root/.rockbox/rockbox-info.txt";then dbs+=("$f");fi
done
[[ ${#dbs[@]} = 1 ]] || { echo "Connect exactly one mounted iPod Video with iTunesDB and working Rockbox. No changes made.";exit 1; }
echo "Reading ${dbs[0]} on the connected player."
work=$(mktemp -d "$HOME/Classic6-Names-XXXXXX")
/usr/bin/perl Mac/ClassicNames.pl "${dbs[0]}" "$work/classic-names.bin"
ditto .rockbox "$work/.rockbox"
mv "$work/classic-names.bin" "$work/.rockbox/classic-names.bin"
echo "Ready. Use the .rockbox in $work for copying and comparing in step 3. Your iPod is unchanged."
open "$work"
