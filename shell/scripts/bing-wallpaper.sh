#!/usr/bin/env bash
# Print the last good path immediately, then today's path once it's complete.
# A nonzero exit asks the shell to retry (including a late regional feed).
set -euo pipefail
cache=$1 day=$2 preferred=${3:-UHD}
[[ $day =~ ^[0-9]{8}$ && $preferred =~ ^(UHD|[0-9]+x[0-9]+)$ ]] || exit 1
mkdir -p -- "$cache"
cd -- "$cache"
shopt -s nullglob

valid() {
    [[ -s $1 ]] && djpeg -strict -scale 1/8 "$1" >/dev/null 2>&1
}

# Keep the requested size in the key even if Bing only offered a fallback.
for file in "$day-$preferred-"*.jpg; do
    if valid "$file"; then
        printf '%s/%s\n' "$cache" "$file"
        exit 0
    fi
done
previous=(????????-*-*.jpg)
for ((i = ${#previous[@]} - 1; i >= 0; i--)); do
    if valid "${previous[i]}"; then
        printf '%s/%s\n' "$cache" "${previous[i]}"
        break
    fi
done

# The regional archive can already be a day ahead of the local clock.
fetch=(curl -qfs --connect-timeout 8 --max-time 30 --max-filesize 20971520)
base=$("${fetch[@]}" 'https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=2' |
    jq -er --arg day "$day" 'first(.images[] | select(.startdate == $day and .wp != false) | .urlbase)')
[[ $base =~ ^/th\?id=OHR\.[a-zA-Z0-9_.-]+$ ]] || exit 1

tmp=$(mktemp .download.XXXXXX)
trap 'rm -f -- "$tmp"' EXIT
sizes=("$preferred")
[[ $preferred == UHD ]] || sizes+=(UHD)
[[ $preferred == 1920x1080 ]] || sizes+=(1920x1080)
for size in "${sizes[@]}"; do
    if "${fetch[@]}" "https://www.bing.com${base}_${size}.jpg" > "$tmp" && valid "$tmp"; then
        file="$day-$preferred-$size.jpg"
        mv -- "$tmp" "$file"
        printf '%s/%s\n' "$cache" "$file"
        stale=()
        for old in "${previous[@]}"; do
            if [[ $old != "$file" ]]; then stale+=("$old"); fi
        done
        if (( ${#stale[@]} > 0 )); then rm -f -- "${stale[@]}"; fi
        exit 0
    fi
done
exit 1
