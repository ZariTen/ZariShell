#!/usr/bin/env bash
# Exercise the real downloader and decoder, replacing only Bing's HTTP responses.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d "${TMPDIR:?}/zs-bing.XXXXXX")
export PATH="$work:$PATH" BING_FIXTURE="$work" ZARISHELL_WALLPAPER_DIR="$work"
printf 'P6\n1 1\n255\nabc' | cjpeg > "$work/local.jpg"
export ZARISHELL_WALLPAPER="$work/local.jpg"
cat > "$work/curl" <<'EOF'
#!/usr/bin/env bash
set -eu
cd "$BING_FIXTURE"
printf '%s\n' "${!#}" >> requests
case "${!#}" in
    https://www.bing.com/HPImageArchive.aspx\?*)
        printf '%s\n' '{"images":[{"startdate":"20270101","urlbase":"/th?id=OHR.New_EN-US123"},{"startdate":"20261231","urlbase":"/th?id=OHR.Old_EN-US456"}]}' ;;
    https://www.bing.com/th\?id=OHR.*_UHD.jpg) printf 'invalid JPEG' ;;
    https://www.bing.com/th\?id=OHR.*.jpg) cat local.jpg ;;
    *) exit 22 ;;
esac
EOF
chmod +x "$work/curl"
bash "$repo/tests/run-qml-regression.sh" bing-wallpaper.qml
[[ $(grep -c HPImageArchive "$work/requests") == 3 ]]
grep -q 'OHR.Old_EN-US456_' "$work/requests"
grep -q 'OHR.New_EN-US123_' "$work/requests"

# A missing feed date must still return the last good JPEG and request a retry.
older="$work/20261231-UHD-1920x1080.jpg"
cp "$work/local.jpg" "$older"
printf 'invalid JPEG' > "$work/20270101-UHD-1920x1080.jpg"
if fallback=$(bash "$repo/shell/scripts/bing-wallpaper.sh" "$work" 20270102 UHD); then
    echo 'FAIL: expected a retry for a missing feed date' >&2
    exit 1
fi
[[ $fallback == "$older" ]] || { echo 'FAIL: skipped older valid cached JPEG' >&2; exit 1; }
