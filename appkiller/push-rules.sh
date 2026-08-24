#!/bin/bash
set -e

ADB="../adb.sh"

echo "=== AppKiller Push Rules ==="
echo ""

# Ensure directory exists
echo "[1/2] Ensuring /sdcard/appkiller/ directory exists..."
$ADB shell mkdir -p /sdcard/appkiller
echo "      Directory ready."
echo ""

# Push rules.json (path as seen inside the Docker container)
echo "[2/2] Pushing rules.json to /sdcard/appkiller/rules.json..."
$ADB push /workspace/appkiller/rules.json /sdcard/appkiller/rules.json
echo "      rules.json pushed successfully."
echo ""

echo "=== Done ==="
echo "Rules updated on the Mi Box. The app will pick up changes automatically."
