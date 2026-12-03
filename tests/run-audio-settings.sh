#!/usr/bin/env bash
# Exercise the real PipeWire API without changing desktop audio or opening hardware.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d "${TMPDIR:?Set TMPDIR to a scratch directory}/zs-pw.XXXXXX")
export PIPEWIRE_RUNTIME_DIR="$work" PIPEWIRE_REMOTE=pipewire-0
export XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state"
pipewire >"$work/pipewire.log" 2>&1 &
server=$!
trap 'kill "$server" ${policy:-} 2>/dev/null || true; wait || true' EXIT
for ((i=0; i<100; i++)); do
    [[ -S "$work/$PIPEWIRE_REMOTE" ]] && break
    sleep 0.05
done
wireplumber --profile=policy >"$work/wireplumber.log" 2>&1 &
policy=$!
for name in speaker-a speaker-b mic-a mic-b; do
    class=Audio/Sink
    [[ "$name" != mic-* ]] || class=Audio/Source
    pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=$name node.description=$name media.class=$class object.linger=true audio.position=[ FL FR ] }"
done
# The fixture has no text fields; ignore Qt's text-input focus warning on teardown.
QT_LOGGING_RULES='qt.qpa.wayland.textinput.warning=false' bash "$repo/tests/run-qml-regression.sh" audio-settings.qml
volume=$(LC_ALL=C wpctl get-volume @DEFAULT_AUDIO_SOURCE@)
printf 'PipeWire input readback: %s\n' "$volume"
[[ "$volume" == 'Volume: 0.42 [MUTED]' ]]
