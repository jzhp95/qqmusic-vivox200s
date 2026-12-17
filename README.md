# QQ Music Gold Coin Center Automation (vivo X200s)

Automated ADB + macOS Swift pixel-classification loop for QQ Music (`com.tencent.qqmusic`) Gold Coin Center (`金币中心`) video and 5-second browse rewards on **vivo X200s (`V2458A`, `1260 x 2800`)**.

## Prerequisites
- **macOS** (uses `swift` + `AppKit` `NSBitmapImageRep` for fast local pixel RGB sampling)
- **ADB** (`adb` in `PATH`, or set `ADB=/path/to/adb`)
- Android device connected via USB or Wireless ADB (`adb devices` shows `device`), currently on the QQ Music Gold Coin Center screen.

## Quick Start
```bash
git clone git@github.com:jzhp95/qqmusic-vivox200s.git
cd qqmusic-vivox200s
./run_coins.sh                  # Auto-detects first ADB device, max 10 videos
./run_coins.sh <device_id> 15   # Specify ADB device ID and max video count
```

## How It Works
Because QQ Music's Gold Coin Center is rendered inside an H5/WebView (`uiautomator dump` only exposes 2 native container nodes), `run_coins.sh` captures `/tmp/qqm_loop_state.png` on each iteration and classifies the current screen state by sampling key pixel RGBs:

| State | Trigger | Action |
| :--- | :--- | :--- |
| `BROWSE_5S` | `浏览5秒再领XX金币` orange button | Tap `(630, 1410)`, wait 7s, return via `monkey`, wait 3s |
| `WATCH_NEXT` | `观看下一条` orange button | Tap `(630, 1595)`, wait 32s |
| `MAIN_VIDEO` | `看视频` button on main Gold Coin Center | Tap `(1060, 1950)`, wait 32s |
| `AD_SCREEN` | Full-screen ad dark top bar | Tap CTA `(630, 2380)`, wait 16s, return via `monkey`, tap close `×` `(1150, 335)` |
| `INAPP_AD` | In-app WebView ad with top-left `×` | Tap `(80, 200)` |
| `OPEN_APP_DIALOG` | System `"QQ音乐"想要打开"..."` dialog | Tap `仅打开一次` `(630, 2270)`, wait 7s, return via `monkey` |
| `UNKNOWN` | Completed or unrecognized screen | Saves `/tmp/qqm_loop_state.png` and exits cleanly |

See [NOTES.md](NOTES.md) for detailed coordinates, RGB thresholds, and troubleshooting notes.
