#!/usr/bin/env bash
# Exercise the real PipeWire API without changing desktop audio or opening hardware.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# Neither fixture needs Qt's text-input integration.
export QT_LOGGING_RULES="${QT_LOGGING_RULES:+$QT_LOGGING_RULES;}qt.qpa.wayland.textinput.warning=false"
source "$repo/tests/lib/pipewire.sh"
pw_start zs-pw
bash "$repo/tests/run-qml-regression.sh" sound-panel.qml
pw_start_policy
for name in speaker-a speaker-b mic-a mic-b; do
    class=Audio/Sink
    [[ "$name" != mic-* ]] || class=Audio/Source
    pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=$name node.description=$name media.class=$class object.linger=true audio.position=[ FL FR ] }"
done
bash "$repo/tests/run-qml-regression.sh" audio-settings.qml
volume=$(LC_ALL=C wpctl get-volume @DEFAULT_AUDIO_SOURCE@)
printf 'PipeWire input readback: %s\n' "$volume"
[[ "$volume" == 'Volume: 0.42 [MUTED]' ]]
volume=$(LC_ALL=C wpctl get-volume @DEFAULT_AUDIO_SINK@)
printf 'PipeWire output readback: %s\n' "$volume"
[[ "$volume" == 'Volume: 0.58' ]]
