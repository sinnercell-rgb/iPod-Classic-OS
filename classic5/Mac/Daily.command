#!/bin/bash
# Single-user, local English ChatGPT note podcast generator and USB queue. No credentials.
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
voice=$(/usr/bin/say -v '?' | awk '/^Daniel[[:space:]]+en[_-]GB[[:space:]]/ {preferred="Daniel"} /[[:space:]]en[_-](GB|US)[[:space:]]/ && !first {first=$0; sub(/[[:space:]]+en[_-](GB|US).*/,"",first)} END {print (preferred ? preferred : first)}')
build_audio() {
    local input="Inbox/Brief-$day.txt" rate=135 seconds
    local out="Audio/$day-Note-EN"
    [[ ! -s "$out.m4a" ]] || return 0
    if [[ ! -s "$input" || -L "$input" ]]; then echo "Waiting for English ChatGPT note: $input";return 0;fi
    [ -n "$voice" ] || { echo "Install an English system voice first.";return 1; }
    [[ $(wc -c <"$input") -le 24000 ]] || return 1
    # Reject Greek text so an old transcript cannot be voiced in English.
    if LC_ALL=en_US.UTF-8 /usr/bin/perl -CSD -ne 'exit 1 if /\p{Greek}/; END {}' "$input"; then :; else
        echo "Expected an English transcript, not Greek.";return 1
    fi
    tr -d '[]' <"$input" >"$tmp/text" || return 1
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
    grep -qx 'Version: Classic-5.0-RC3' "$root/.rockbox/rockbox-info.txt" || continue
    devices+=("$root")
done
[[ ${#devices[@]} = 1 ]] || exit 0
root=${devices[0]}
[[ ! -L "$root/Podcasts" ]] || exit 1
mkdir -p "$root/Podcasts"
# Newest seven dates only. Never remove an existing recording.
days=0;last=
for src in $(printf '%s\n' Audio/????-??-??-Note-EN.m4a | LC_ALL=C sort -r); do
    [[ -f "$src" && ! -L "$src" && "$src" =~ ^Audio/[0-9-]+-Note-EN\.m4a$ ]] || continue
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
