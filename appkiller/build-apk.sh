#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="appkiller-builder"

echo "==> Building Docker image: ${IMAGE_NAME}"
docker build -t "${IMAGE_NAME}" -f "${SCRIPT_DIR}/Dockerfile.build" "${SCRIPT_DIR}"

echo "==> Running build inside container..."
docker run --rm \
    -v "${SCRIPT_DIR}:/app" \
    "${IMAGE_NAME}"

APK_PATH="${SCRIPT_DIR}/app/build/outputs/apk/debug/app-debug.apk"

if [ -f "${APK_PATH}" ]; then
    cp "${APK_PATH}" "${SCRIPT_DIR}/app-debug.apk"
    echo "==> APK copied to: ${SCRIPT_DIR}/app-debug.apk"
else
    echo "ERROR: APK not found at ${APK_PATH}"
    exit 1
fi
