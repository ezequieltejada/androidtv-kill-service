# ADB Mi Box — Project Notes

## Device Info

- **Model:** MIBOX4 (Xiaomi Mi Box S)
- **Android version:** 9
- **IP address:** 192.168.1.132
- **ADB port:** 5555
- **WiFi:** DIGIFIBRA-PLUS-kFYU, 5GHz (5260MHz), 433Mbps, RSSI ~-42
- **Bluetooth Remote:** Xiaomi RC (BLE, MAC: 41:42:1F:BB:77:BB)

## Architecture

This project uses Docker to avoid installing ADB tools on the host. Everything runs through a lightweight container with `--network host` so it can reach the Mi Box on the local network.

### Key files

| File | Purpose |
|------|---------|
| `Dockerfile` | Builds the `adb-tools` image (Ubuntu 24.04 + adb, nmap, ping, net-tools) |
| `adb.sh` | Convenience script to run ADB commands without typing docker commands |
| `.adb-keys/` | Persistent ADB RSA keys (mounted into the container at `/root/.android`) |

## Setup

### Prerequisites

- Docker installed on the host
- Mi Box and host on the same local network (192.168.1.x)
- ADB debugging enabled on the Mi Box:
  1. Settings → Device Preferences → About → tap "Build" 7 times (enables Developer Options)
  2. Settings → Device Preferences → Developer options → enable **Network debugging**

### Build the image

```bash
docker build -t adb-tools .
```

### First connection

On first connect, the Mi Box will show an authorization dialog on the TV screen. Accept it (and tick "Always allow from this computer" if available). The RSA keys are stored in `.adb-keys/` so subsequent connections authenticate automatically.

## Usage

```bash
# List connected devices
./adb.sh devices

# Open an interactive shell on the Mi Box
./adb.sh shell

# Run a single command
./adb.sh shell getprop ro.product.model

# Install an APK (place it in the project directory first)
./adb.sh install app.apk

# Take a screenshot and pull it
./adb.sh shell screencap -p /sdcard/screen.png
./adb.sh pull /sdcard/screen.png

# Send remote-control key events
./adb.sh shell input keyevent 26    # Power
./adb.sh shell input keyevent 3     # Home
./adb.sh shell input keyevent 4     # Back

# List installed packages
./adb.sh shell pm list packages

# Interactive mode (drops into bash inside the container with ADB already connected)
./adb.sh
```

## Changes Applied

### Apps Removed

All removed with `pm uninstall -k --user 0` (can be restored with `cmd package install-existing`).

| Package | App | Reason |
|---------|-----|--------|
| `com.google.android.youtube.tv` | YouTube | Replaced by SmartTube |
| `com.google.android.youtube.tvmusic` | YouTube Music | Unused |
| `com.netflix.ninja` | Netflix | Remapped button to SmartTube via Projectivy |
| `com.amazon.amazonvideo.livingroom` | Prime Video | Remapped button to MagisTV via Projectivy |
| `com.google.android.backdrop` | Google Screensaver | 80 MB RAM, Projectivy has its own |
| `com.google.android.tvlauncher` | Google TV Launcher | 64 MB RAM, using Projectivy |
| `com.google.android.katniss` | Google Assistant | 87 MB RAM, unused |
| `com.google.android.tvrecommendations` | Recommendations | 20 MB RAM, bloat |
| `com.miui.tv.analytics` | Xiaomi Telemetry | 13 MB RAM, telemetry |
| `com.xiaomi.mitv.updateservice` | Xiaomi Updates | 23 MB RAM |
| `com.rma.speedtesttv` | Speed Test | 18 MB RAM, unused |
| `com.google.android.tungsten.setupwraith` | Setup Wizard | 10 MB RAM |
| `com.xiaomi.android.tvsetup.partnercustomizer` | Partner Customizer | 12 MB RAM |

**Total RAM freed:** ~260 MB

### Restore any removed app

```bash
./adb.sh shell cmd package install-existing <package.name>
```

### Bluetooth Remote Optimizations

Applied to reduce lag, disconnections, and missed key presses:

| Setting | Before | After | Why |
|---------|--------|-------|-----|
| `ble_scan_always_enabled` | off | 1 | Keeps BLE radio active, faster reconnections |
| `ble_scan_low_power_interval_ms` | 10240 | 5120 | Scans for the remote twice as frequently |
| `ble_scan_low_power_window_ms` | 512 | 1024 | Listens longer during each scan window |
| `wifi_sleep_policy` | 2 | 0 | Prevents network state changes that disrupt BT |
| `wifi_scan_always_enabled` | 0 | 0 | Confirmed off — WiFi scanning interferes with BLE |
| `window_animation_scale` | 1.0 | 0.5 | Reduces perceived UI lag |
| `transition_animation_scale` | 1.0 | 0.5 | Reduces perceived UI lag |
| `animator_duration_scale` | null | 0.5 | Reduces perceived UI lag |

WiFi is on 5GHz (5260MHz) — no interference with BLE on 2.4GHz. ✓

### Button Remapping

The remote has dedicated Netflix and Prime Video buttons that are intercepted at the framework level:

| Button | Keycode | Original action | New action |
|--------|---------|-----------------|------------|
| Netflix | 1001 | Launch Netflix | Launch SmartTube (via Projectivy) |
| Prime Video | 191 (BUTTON_4) | Launch Prime Video | Launch MagisTV/Xuper `com.android.mgstv` (via Projectivy) |

Remapping is handled by **Projectivy Launcher** (`com.spocky.projengmenu`) via its Accessibility Service (already enabled). Configure in Projectivy Settings → Button Remapping.

### Key Layout Reference (Xiaomi RC)

File: `/vendor/usr/keylayout/Vendor_2717_Product_32b9.kl`

| Scancode | Mapped to | Physical button |
|----------|-----------|-----------------|
| 158 | BACK | Back |
| 139 | MENU | Menu |
| 108 | DPAD_DOWN | D-pad Down |
| 103 | DPAD_UP | D-pad Up |
| 172 | HOME | Home |
| 105 | DPAD_LEFT | D-pad Left |
| 106 | DPAD_RIGHT | D-pad Right |
| 115 | VOLUME_UP | Volume Up |
| 114 | VOLUME_DOWN | Volume Down |
| 116 | POWER | Power |
| 353 | DPAD_CENTER | OK/Select |
| 582 | ASSIST | Google Assistant |
| 580 | ALL_APPS | Apps |
| 393 | NETFLIX | Netflix (keycode 1001 at framework level) |
| 399 | BUTTON_2 | Unknown dedicated button |
| 401 | BUTTON_3 | Unknown dedicated button |
| 400 | BUTTON_4 | Prime Video (keycode 191 at framework level) |

## Installed Apps (kept)

| Package | App |
|---------|-----|
| `org.smarttube.stable` | SmartTube (YouTube replacement) |
| `com.spocky.projengmenu` | Projectivy Launcher |
| `com.privateinternetaccess.android` | PIA VPN |
| `com.android.mgstv` | MagisTV/Xuper |
| `com.fctv77.app` | FCTV77 |
| `com.stremio.one` | Stremio |
| `com.tailscale.ipn` | Tailscale |
| `com.google.android.gms` | Google Play Services (core) |
| `com.android.vending` | Google Play Store |
| `com.google.android.apps.mediashell` | Chromecast receiver |
| `com.live.geesports` | GeeSports |
| `app.netmirror.newtv` | NetMirror |
| `com.esaba.downloader` | Downloader |
| `com.goodtoolapps.zeus` | Zeus (browser) |

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `failed to authenticate` | Check the TV for an authorization prompt. If keys were lost, delete `.adb-keys/` and reconnect. |
| `unable to connect` | Verify Mi Box IP hasn't changed (check Settings → About → Status). Ensure network debugging is on. |
| Connection timeout | Make sure host and Mi Box are on the same network. Test with `ping 192.168.1.132`. |
| `device offline` | Run `./adb.sh disconnect` then `./adb.sh devices` to reconnect. |
| Remote lag returns | Check `dumpsys meminfo` for memory pressure. Kill background apps or remove more bloat. |
| Button remap not working | Verify Projectivy Accessibility Service is enabled: `./adb.sh shell settings get secure enabled_accessibility_services` |
| Cast opens wrong player | Chromecast protocol is handled by `com.google.android.apps.mediashell` at system level — cannot be redirected to SmartTube. Use SmartTube's "Link with phone" feature instead. |

## Network Details

- Host subnet: 192.168.1.0/24 (home network)
- The Docker container uses `--network host` so it shares the host's network stack directly — no port mapping needed.
