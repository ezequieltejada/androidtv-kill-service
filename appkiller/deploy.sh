#!/bin/bash
set -e

ADB="../adb.sh"
# Paths as seen inside the Docker container (adb.sh mounts project root at /workspace)
APK="/workspace/appkiller/app-debug.apk"
RULES="/workspace/appkiller/rules.json"
PACKAGE="com.etejada.appkiller"
SERVICE="$PACKAGE/$PACKAGE.AppKillerService"

echo "=== AppKiller Deploy Script ==="
echo ""

# Step 1: Install APK
echo "[1/4] Installing APK on Mi Box..."
$ADB install -r "$APK"
echo "      APK installed successfully."
echo ""

# Step 2: Create directory on device
echo "[2/4] Creating /sdcard/appkiller/ directory..."
$ADB shell mkdir -p /sdcard/appkiller
echo "      Directory created."
echo ""

# Step 3: Push rules.json
echo "[3/4] Pushing rules.json to /sdcard/appkiller/rules.json..."
$ADB push "$RULES" /sdcard/appkiller/rules.json
echo "      rules.json pushed successfully."
echo ""

# Step 4: Grant storage permission
echo "[4/5] Granting storage permission..."
$ADB shell pm grant "$PACKAGE" android.permission.READ_EXTERNAL_STORAGE
echo "      Permission granted."
echo ""

# Step 5: Enable accessibility service
echo "[5/5] Enabling accessibility service..."
CURRENT_SERVICES=$($ADB shell settings get secure enabled_accessibility_services 2>/dev/null | tr -d '\r')

if [ -z "$CURRENT_SERVICES" ] || [ "$CURRENT_SERVICES" = "null" ]; then
    # No existing services, set ours directly
    $ADB shell settings put secure enabled_accessibility_services "$SERVICE"
elif echo "$CURRENT_SERVICES" | grep -q "$SERVICE"; then
    echo "      Service already enabled, skipping."
else
    # Append our service with colon separator
    $ADB shell settings put secure enabled_accessibility_services "$CURRENT_SERVICES:$SERVICE"
fi
echo "      Accessibility service enabled."
echo ""

echo "=== Deployment Complete ==="
echo ""
echo "AppKiller has been deployed to the Mi Box."
echo ""
echo "If the accessibility service doesn't start automatically:"
echo "  1. Go to Settings > Accessibility on the Mi Box"
echo "  2. Find 'AppKiller' and enable it"
echo ""
echo "To update rules without reinstalling, run: ./push-rules.sh"
