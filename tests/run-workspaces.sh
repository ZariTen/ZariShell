#!/usr/bin/env bash
# Exercise real QML workspace-style bindings and persistence across restarts
# without touching the user's settings or desktop.
set -euo pipefail
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
: "${TMPDIR:?Set TMPDIR to a scratch directory}"
export ZS_WORK_DIR
ZS_WORK_DIR=$(mktemp -d "$TMPDIR/zarishell-workspaces.XXXXXX")
unset ZARISHELL_TEST_RELOAD
bash "$repo/tests/run-qml-regression.sh" workspaces.qml
export ZARISHELL_TEST_RELOAD=1
bash "$repo/tests/run-qml-regression.sh" workspaces.qml
