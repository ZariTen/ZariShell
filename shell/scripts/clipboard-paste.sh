#!/bin/sh
# Decode binary clipboard bytes into a private unlinked tmpfs file, then exec
# wl-copy so no shell stays resident in RAM while owning the Wayland selection.
decode=
tmp=
cancelled=0
cleanup() {
    if [ -n "$tmp" ]; then
        rm -f -- "$tmp"
        tmp=
    fi
}
stop_children() {
    cancelled=1
    trap '' HUP INT TERM
    if [ -n "$decode" ]; then kill -TERM "$decode" 2>/dev/null || :; fi
    cleanup
}
trap stop_children HUP INT TERM
trap cleanup EXIT

tmp_base=${TMPDIR:-/tmp}
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -d "$XDG_RUNTIME_DIR" ] && [ -w "$XDG_RUNTIME_DIR" ]; then
    tmp_base=$XDG_RUNTIME_DIR
fi
tmp=$(mktemp "$tmp_base/zarishell-clip.XXXXXX") || exit 1
if [ "$cancelled" -ne 0 ]; then
    cleanup
    exit 143
fi

cliphist decode "$1" > "$tmp" &
decode=$!
if [ "$cancelled" -ne 0 ]; then stop_children; fi
wait "$decode" 2>/dev/null
status=$?
decode=
if [ "$cancelled" -ne 0 ]; then
    cleanup
    exit 143
fi
if [ "$status" -ne 0 ]; then
    cleanup
    exit "$status"
fi

exec 0<"$tmp"
cleanup
trap - HUP INT TERM EXIT
exec wl-copy --foreground
