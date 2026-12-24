#!/usr/bin/env bash
# Private PipeWire graph: silence and test patterns only, no real devices.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
for element in pipewiresrc pipewiresink videotestsrc audiotestsrc fakesink; do
    gst-inspect-1.0 "$element" >/dev/null
done
source "$repo/tests/lib/pipewire.sh"
pw_start zs-privacy
pw_start_policy
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=speaker media.class=Audio/Sink object.linger=true audio.position=[ FL FR ] }'
gst-launch-1.0 -q audiotestsrc is-live=true wave=silence ! audio/x-raw,rate=48000,channels=2 ! \
    pipewiresink mode=provide stream-properties='props,media.class=Audio/Source,node.name=mic' &
PW_PIDS+=("$!")
pattern() {
    exec gst-launch-1.0 -q videotestsrc is-live=true ! video/x-raw,format=RGB,width=160,height=120,framerate=10/1 ! \
        pipewiresink mode=provide stream-properties="props,media.class=Video/Source,$1"
}
pattern 'node.name=cam,media.role=Camera' &
PW_PIDS+=("$!")
pattern 'node.name=portal,media.name=xdph-streaming-test' &
PW_PIDS+=("$!")
export ZS_PRIVACY_TEST="$work"
bash "$repo/tests/run-qml-regression.sh" privacy.qml
