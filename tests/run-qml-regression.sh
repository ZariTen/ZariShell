#!/usr/bin/env bash
# Keep the copied config and logs for inspection; never touch the live shell.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
fixture=${1:?Usage: run-qml-regression.sh fixture.qml}
[[ "$fixture" == *.qml && "$fixture" != */* && -f "$repo/tests/$fixture" ]] || exit 1
: "${TMPDIR:?Set TMPDIR to a scratch directory}"
if [[ -n "${ZS_WORK_DIR:-}" ]]; then
    work=$ZS_WORK_DIR
    mkdir -p "$work"
else
    work=$(mktemp -d "$TMPDIR/zs-qml.XXXXXX")
fi
printf 'Scratch: %s\n' "$work"
mkdir -p "$work/config/zarishell" "$work/cache" "$work/state"
if [[ ! -d "$work/shell" ]]; then
    cp -rL "$repo/shell" "$work/shell"
    cp "$repo/tests/$fixture" "$work/shell/shell.qml"
    cp "$repo/tests/lib/TestHelpers.js" "$work/shell/TestHelpers.js"
fi
# Isolate XDG_RUNTIME_DIR in a short /tmp dir (staying well under Linux's
# 108-byte UNIX socket path limit) and start a private, activation-free session
# D-Bus so tests never collide with the live desktop's NotificationServer or
# activate a second xdg-document-portal that unmounts the user's $XDG_RUNTIME_DIR/doc.
orig_runtime=${XDG_RUNTIME_DIR:-}
rt=$(mktemp -d /tmp/zs-rt.XXXXXX)
chmod 700 "$rt"
dbus_pid=
cleanup() {
    if [[ -n "$dbus_pid" ]]; then
        kill "$dbus_pid" 2>/dev/null || true
        wait "$dbus_pid" 2>/dev/null || true
    fi
    rm -rf "$rt"
}
trap cleanup EXIT

if [[ -n "${WAYLAND_DISPLAY:-}" && "$WAYLAND_DISPLAY" != /* && -n "$orig_runtime" && -e "$orig_runtime/$WAYLAND_DISPLAY" ]]; then
    ln -s "$orig_runtime/$WAYLAND_DISPLAY" "$rt/$WAYLAND_DISPLAY"
fi
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" && -n "$orig_runtime" && -d "$orig_runtime/hypr" ]]; then
    ln -s "$orig_runtime/hypr" "$rt/hypr"
fi
if [[ -z "${PIPEWIRE_RUNTIME_DIR:-}" && -n "$orig_runtime" && -S "$orig_runtime/pipewire-0" ]]; then
    ln -s "$orig_runtime/pipewire-0" "$rt/pipewire-0"
fi

if command -v dbus-daemon >/dev/null 2>&1; then
    dbus_conf="$rt/dbus-session.conf"
    cat > "$dbus_conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:path=$rt/bus</listen>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF
    dbus-daemon --config-file="$dbus_conf" --nofork >/dev/null 2>&1 &
    dbus_pid=$!
    for ((i = 0; i < 50; i++)); do
        [[ -S "$rt/bus" ]] && break
        sleep 0.02
    done
    export DBUS_SESSION_BUS_ADDRESS="unix:path=$rt/bus"
fi

export XDG_RUNTIME_DIR="$rt"
export XDG_CONFIG_HOME="$work/config" XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state"
export QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software QT_QPA_PLATFORMTHEME=generic
export QS_LOCK_PREVIEW=0
unset QS_CONFIG_PATH QS_CONFIG_NAME QS_MANIFEST ZARISHELL_THEME
status=0
output=$(timeout 20s quickshell --no-color -p "$work/shell" 2>&1) || status=$?
printf '%s\n' "$output" | tee "$work/output.log"
[[ "$status" == 0 ]] || exit 1
# A headless Wayland compositor need not provide Hyprland IPC.
diagnostics=$output
if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    diagnostics=${diagnostics//$'  WARN: $HYPRLAND_INSTANCE_SIGNATURE is unset. Cannot connect to hyprland.'/}
fi
case "$diagnostics" in
    *FAIL*|*ERROR*|*WARN*) exit 1 ;;
esac
case "$output" in
    *"PASS QML regression tests"*) ;;
    *) exit 1 ;;
esac
