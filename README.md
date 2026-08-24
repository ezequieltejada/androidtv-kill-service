# Mi Box ADB Toolkit

Docker-based ADB toolkit for managing a Xiaomi Mi Box S (Android 9) over the network — no local Android tools required.

Includes **AppKiller**, a minimal AccessibilityService that automatically kills background apps when a target app comes to the foreground, freeing RAM on the resource-constrained Mi Box.

## Prerequisites

- Docker installed on the host
- Mi Box and host on the same local network
- ADB Network Debugging enabled on the Mi Box:
  1. Settings → Device Preferences → About → tap "Build" 7 times
  2. Settings → Device Preferences → Developer options → enable **Network debugging**

## Quick Start

```bash
# Build the ADB tools image
docker build -t adb-tools .

# Verify connection (accept the prompt on the TV first time)
./adb.sh devices

# Run any ADB command
./adb.sh shell getprop ro.product.model
```

## Project Structure

```
.
├── adb.sh                  # ADB wrapper (runs commands via Docker)
├── Dockerfile              # ADB tools Docker image
├── AGENT.md                # Device notes, optimizations, app list
├── .adb-keys/              # Persistent ADB RSA keys (gitignored)
└── appkiller/              # AppKiller Android app
    ├── app/                # Android source (Java)
    ├── build.gradle        # Root Gradle config
    ├── settings.gradle     # Gradle settings
    ├── gradle.properties   # Gradle properties
    ├── Dockerfile.build    # Docker image for building the APK
    ├── build-apk.sh        # Build the APK via Docker
    ├── deploy.sh           # Install APK + push rules + enable service
    ├── push-rules.sh       # Update rules without reinstalling
    └── rules.json          # Kill rules config (pushed to device)
```

## ADB Wrapper Usage

All ADB commands go through `./adb.sh`, which handles Docker, networking, and key management transparently.

```bash
# Interactive shell on the Mi Box
./adb.sh shell

# Install an APK
./adb.sh install some-app.apk

# List installed packages
./adb.sh shell pm list packages

# Send remote key events
./adb.sh shell input keyevent 3     # Home
./adb.sh shell input keyevent 4     # Back

# Interactive mode (bash inside the container)
./adb.sh
```

## AppKiller

A 14KB AccessibilityService app that monitors foreground app changes and force-stops configured apps. Zero polling — purely event-driven, minimal resource usage on the device.

### How It Works

1. The service listens for `TYPE_WINDOW_STATE_CHANGED` accessibility events
2. When the foreground app matches a trigger in `rules.json`, it runs `am force-stop` on each app in the kill list
3. Rules are reloaded from disk on every trigger, so config changes take effect immediately

### Build

```bash
cd appkiller
./build-apk.sh
```

This builds a Docker image with the Android SDK and Gradle, compiles the APK, and outputs `app-debug.apk` in the `appkiller/` directory.

### Deploy

```bash
cd appkiller
./deploy.sh
```

The deploy script:
1. Installs the APK on the Mi Box
2. Creates `/sdcard/appkiller/` on the device
3. Pushes `rules.json` to the device
4. Grants storage permission (for reading the config file)
5. Enables the accessibility service (appended to existing services)

### Configuration

Edit `rules.json` to define your kill rules:

```json
{
  "rules": [
    {
      "trigger": "com.android.mgstv",
      "kill": ["org.smarttube.stable", "com.fctv77.app"]
    },
    {
      "trigger": "org.smarttube.stable",
      "kill": ["com.android.mgstv", "com.fctv77.app"]
    },
    {
      "trigger": "com.fctv77.app",
      "kill": ["com.android.mgstv", "org.smarttube.stable"]
    }
  ]
}
```

Each rule means: "when `trigger` comes to the foreground, force-stop everything in `kill`."

After editing, push the updated config without reinstalling:

```bash
cd appkiller
./push-rules.sh
```

### Logs

Monitor the service in real-time:

```bash
./adb.sh shell logcat -s 'AppKillerService:*'
```

Example output:
```
D AppKillerService: Foreground changed to: com.android.mgstv
D AppKillerService: Trigger matched: com.android.mgstv, killing 2 apps
D AppKillerService: Force-stopping: org.smarttube.stable
D AppKillerService: Force-stopping: com.fctv77.app
```

### Finding Package Names

To discover the package name of any app:

```bash
# List all installed packages
./adb.sh shell pm list packages

# Find a specific app
./adb.sh shell pm list packages | grep -i "netflix"

# Get the current foreground app
./adb.sh shell "dumpsys activity activities | grep mResumedActivity"
```

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `failed to authenticate` | Accept the authorization prompt on the TV. If keys were lost, delete `.adb-keys/` and reconnect. |
| `unable to connect` | Verify Mi Box IP (check Settings → About → Status). Ensure network debugging is on. |
| Permission denied reading rules | Run: `./adb.sh shell pm grant com.etejada.appkiller android.permission.READ_EXTERNAL_STORAGE` |
| Service not triggering | Check it's enabled: `./adb.sh shell settings get secure enabled_accessibility_services` |
| Service killed by OS | Low memory — consider removing more bloat apps (see AGENT.md) |
| Need to disable AppKiller | `./adb.sh shell settings put secure enabled_accessibility_services com.spocky.projengmenu/.services.ProjectivyAccessibilityService` |
| Rebuild after code changes | `cd appkiller && ./build-apk.sh && ./deploy.sh` |

## Device Info

| Property | Value |
|----------|-------|
| Model | MIBOX4 (Xiaomi Mi Box S) |
| Android | 9 (API 28) |
| IP | 192.168.1.132:5555 |
| Network | `--network host` Docker (no port mapping needed) |

See [AGENT.md](AGENT.md) for detailed device notes, removed bloatware, BLE remote optimizations, and button remapping config.
