# Shared helper to boot an isolated private PipeWire (+ optional WirePlumber)
# instance inside $work with automatic cleanup on EXIT.

PW_PIDS=()

pw_cleanup() {
    if ((${#PW_PIDS[@]} > 0)); then
        kill "${PW_PIDS[@]}" 2>/dev/null || true
    fi
    wait || true
}

pw_start() {
    local prefix=${1:-zs-pw}
    work=$(mktemp -d "${TMPDIR:?Set TMPDIR to a scratch directory}/${prefix}.XXXXXX")
    export PIPEWIRE_RUNTIME_DIR="$work" PIPEWIRE_REMOTE=pipewire-0
    export XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state"
    trap pw_cleanup EXIT
    pipewire >"$work/pipewire.log" 2>&1 &
    PW_PIDS+=("$!")
    for ((i = 0; i < 100; i++)); do
        [[ -S "$work/$PIPEWIRE_REMOTE" ]] && break
        sleep 0.05
    done
    [[ -S "$work/$PIPEWIRE_REMOTE" ]]
}

pw_start_policy() {
    wireplumber --profile=policy >"$work/wireplumber.log" 2>&1 &
    PW_PIDS+=("$!")
}
