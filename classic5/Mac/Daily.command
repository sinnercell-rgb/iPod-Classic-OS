#!/bin/bash
# Single-user, local Greek podcast generator and USB queue. No credentials.
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin TZ=Europe/Athens
cd "$(dirname "$0")"
home="$HOME/Library/Application Support/Classic5"
[ "$PWD" = "$home" ] || { echo "Run Enable Daily first."; exit 1; }
mkdir -p Audio Inbox
[ -s paired ] || exit 1
pair=$(cat paired)
[[ "$pair" =~ ^[A-Fa-f0-9-]+$ ]] || exit 1
day=$(date +%F)
if (( 10#$(date +%H) < 8 )); then day=$(date -v-1d +%F); fi
tmp=$(mktemp -d "$home/.work.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
voice=$(/usr/bin/say -v '?' | awk '!found && /[[:space:]]el[_-]GR[[:space:]]/ {found=1;sub(/[[:space:]]+el[_-]GR.*/,"");print}')
build_audio() {
    local edition=ECB input="Inbox/Brief-$day.txt" rate=135 seconds
    if [[ -s "$input" && ! -L "$input" ]]; then edition=Note; fi
    local out="Audio/$day-$edition"
    [[ ! -s "$out.m4a" ]] || return 0
    [ -n "$voice" ] || { echo "Install a Greek system voice first.";return 1; }
    if [[ $edition = Note ]]; then
        [[ $(wc -c <"$input") -le 24000 ]] || return 1
        tr -d '[]' <"$input" >"$tmp/text" || return 1
    else
        curl --fail --silent --show-error --max-time 25 --retry 1 https://www.ecb.europa.eu/stats/eurofxref/eurofxref-hist-90d.xml -o "$tmp/rates" || return 1
        [[ $(wc -c <"$tmp/rates") -lt 120000 ]] || return 1
        osascript -l JavaScript Brief.js "$day" "$(cat "$tmp/rates")" >"$tmp/text" || return 1
    fi
    [[ $(wc -w <"$tmp/text") -ge 120 ]] || return 1
    for pass in 1 2; do
        say -v "$voice" -r "$rate" -f "$tmp/text" -o "$tmp/$pass.aiff" || return 1
        seconds=$(LC_ALL=C afinfo "$tmp/$pass.aiff" | awk '/estimated duration/ {print $3;exit}') || return 1
        [[ "$seconds" =~ ^[0-9]+([.][0-9]+)?$ ]] || return 1
        rate=$(awk -v r="$rate" -v s="$seconds" 'BEGIN{n=r*s/150; print int(n<105?105:n>185?185:n)}')
    done
    afconvert -f m4af -d aac -b 64000 "$tmp/2.aiff" "$tmp/episode.m4a" || return 1
    afinfo "$tmp/episode.m4a" >/dev/null || return 1
    [[ -s "$tmp/episode.m4a" ]] || return 1
    mv "$tmp/text" "$out.txt" && mv "$tmp/episode.m4a" "$out.m4a" || return 1
    echo "$out generated, approximately $seconds seconds"
}
if [ ! -e ".retry-$day" ] || [ -n "$(find ".retry-$day" -mmin +29 -print)" ] || [ -s "Inbox/Brief-$day.txt" ]; then
    if ! build_audio; then touch ".retry-$day"; echo "Brief unavailable. Last successful files preserved."; fi
fi
shopt -s nullglob
devices=()
for f in /Volumes/*/.rockbox/classic-pair.txt; do
    [[ -f "$f" && ! -L "$f" && "$(cat "$f")" = "$pair" ]] || continue
    root=${f%/.rockbox/*}
    [[ ! -L "$root/.rockbox" && -f "$root/.rockbox/rocks/apps/weather.rock" ]] || continue
    grep -qx 'Target: ipodvideo' "$root/.rockbox/rockbox-info.txt" || continue
    grep -qx 'Version: Classic-5.0-RC2' "$root/.rockbox/rockbox-info.txt" || continue
    devices+=("$root")
done
[[ ${#devices[@]} = 1 ]] || exit 0
root=${devices[0]}
[[ ! -L "$root/Podcasts" ]] || exit 1
mkdir -p "$root/Podcasts"
# Newest seven dates only. Never remove an existing recording.
days=0;last=
for src in $(printf '%s\n' Audio/????-??-??-{Note,ECB}.m4a | LC_ALL=C sort -r); do
    [[ -f "$src" && ! -L "$src" && "$src" =~ ^Audio/[0-9-]+-(Note|ECB)\.m4a$ ]] || continue
    d=${src:6:10}
    [[ "$last" != "$d" ]] || continue
    last=$d;days=$((days+1)); [[ $days -le 7 ]] || break
    dest="$root/Podcasts/${src#Audio/}"
    [[ ! -e "$dest" && ! -L "$dest" ]] || continue
    [[ "$(cat "$root/.rockbox/classic-pair.txt")" = "$pair" ]] || exit 1
    free=$(df -k "$root" | awk 'END{print $4}')
    [[ "$free" =~ ^[0-9]+$ ]] && (( free > 102400 )) || { echo "Keep 100 MB free.";exit 1; }
    part=$(mktemp "$root/Podcasts/.brief.XXXXXX")
    if cp "$src" "$part" && cmp -s "$src" "$part"; then
        mv -n "$part" "$dest"
        echo "Copied $dest"
    else
        rm -f "$part"; echo "Copy failed";exit 1
    fi
done
if [[ ! -f weather-last || -n "$(find weather-last -mmin +179 -print)" || ! -s "$root/.rockbox/athens-weather.txt" ]]; then
    /bin/bash "Sync Weather.command" "$root" && touch weather-last
fi
