#!/usr/bin/env bash
# Private PipeWire graph: silence and test patterns only, no real devices.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d "${TMPDIR:?}/zs-privacy.XXXXXX")
export PIPEWIRE_RUNTIME_DIR="$work" PIPEWIRE_REMOTE=pipewire-0
export XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state"
for element in pipewiresrc pipewiresink videotestsrc audiotestsrc fakesink; do
    gst-inspect-1.0 "$element" >/dev/null
done
pipewire >"$work/pipewire.log" 2>&1 &
server=$!
trap 'kill "$server" ${policy:-} ${mic:-} ${camera:-} ${screen:-} 2>/dev/null || true; wait || true' EXIT
for i in {1..100}; do
    [[ -S "$work/$PIPEWIRE_REMOTE" ]] && break
    sleep .05
done
[[ -S "$work/$PIPEWIRE_REMOTE" ]]
wireplumber --profile=policy >"$work/policy.log" 2>&1 &
policy=$!
pw-cli create-node adapter '{ factory.name=support.null-audio-sink node.name=speaker media.class=Audio/Sink object.linger=true audio.position=[ FL FR ] }'
gst-launch-1.0 -q audiotestsrc is-live=true wave=silence ! audio/x-raw,rate=48000,channels=2 ! \
    pipewiresink mode=provide stream-properties='props,media.class=Audio/Source,node.name=mic' &
mic=$!
pattern() {
    exec gst-launch-1.0 -q videotestsrc is-live=true ! video/x-raw,format=RGB,width=160,height=120,framerate=10/1 ! \
        pipewiresink mode=provide stream-properties="props,media.class=Video/Source,$1"
}
pattern 'node.name=cam,media.role=Camera' &
camera=$!
pattern 'node.name=portal,media.name=xdph-streaming-test' &
screen=$!
export ZS_PRIVACY_TEST="$work"
bash "$repo/tests/run-qml-regression.sh" privacy.qml