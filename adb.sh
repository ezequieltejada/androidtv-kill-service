#!/usr/bin/env bash
# Convenience script to run ADB commands against the Mi Box via Docker.
# Usage:
#   ./adb.sh shell pm list packages
#   ./adb.sh install app.apk
#   ./adb.sh shell input keyevent 26
#   ./adb.sh devices
#   ./adb.sh (no args → opens interactive shell inside the container)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MIBOX_IP="192.168.1.132"
MIBOX_PORT="5555"
IMAGE="adb-tools"
KEYS_DIR="$SCRIPT_DIR/.adb-keys"

# Ensure keys directory exists
mkdir -p "$KEYS_DIR"

if [ $# -eq 0 ]; then
  # Interactive mode — drop into a bash shell with ADB connected
  docker run --rm -it --network host \
    -v "$KEYS_DIR:/root/.android" \
    -v "$SCRIPT_DIR:/workspace" \
    "$IMAGE" -c "adb connect $MIBOX_IP:$MIBOX_PORT > /dev/null 2>&1; exec bash"
else
  # Run the provided ADB command
  docker run --rm --network host \
    -v "$KEYS_DIR:/root/.android" \
    -v "$SCRIPT_DIR:/workspace" \
    "$IMAGE" -c "adb connect $MIBOX_IP:$MIBOX_PORT > /dev/null 2>&1; adb $*"
fi
