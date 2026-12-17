#!/usr/bin/env bash
set -euo pipefail

ADB="${ADB:-$(command -v adb || echo /Users/xusong/Library/Android/sdk/platform-tools/adb)}"
DEV="${1:-$($ADB devices | awk 'NR>1 && $2=="device" {print $1; exit}')}"
TMP_PNG="/tmp/qqm_loop_state.png"

if [ -z "$DEV" ]; then
    echo "No ADB device connected"
    exit 1
fi

capture() {
    $ADB -s "$DEV" exec-out screencap -p > "$TMP_PNG"
}

# Classify current screen by sampling key UI pixel colors via Swift AppKit (built-in on macOS).
classify_screen() {
    swift -e '
    import AppKit
    guard let img = NSImage(contentsOfFile: "'"$TMP_PNG"'"),
          let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff) else {
        print("UNKNOWN"); exit(0)
    }
    func rgb(_ x: Int, _ y: Int) -> (Int, Int, Int) {
        let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) ?? .black
        return (Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }
    func isOrange(_ c: (Int, Int, Int)) -> Bool {
        return c.0 > 220 && c.1 > 100 && c.1 < 180 && c.2 < 90
    }
    let c5s = rgb(415, 1410)       // 浏览5秒再领XX金币 button (left edge, outside text)
    let cNext = rgb(415, 1595)     // 观看下一条 button (left edge, outside text)
    let cVideo = rgb(1060, 1950)   // 看视频 button on main Gold Coin Center
    let cTopBar = rgb(630, 180)    // Dark black top bar of full-screen ad
    let cAdOrange = rgb(630, 450)  // Orange background of China Unicom full-screen ad
    let cExitBtn = rgb(350, 1680)  // Red "点击立即浏览/点击继续浏览" button on exit popup
    let cTopLeftX = rgb(80, 200)   // White X at top-left of in-app WebView ad
    let cDialogTop = rgb(630, 1750) // White top of system "QQ音乐想要打开..." dialog
    if cExitBtn.0 > 220 && cExitBtn.1 < 100 && cExitBtn.2 < 100 { print("EXIT_CONFIRM") }
    else if (cTopBar.0 < 30 && cTopBar.1 < 30 && cTopBar.2 < 30) || isOrange(cAdOrange) { print("AD_SCREEN") }
    else if isOrange(c5s) { print("BROWSE_5S") }
    else if isOrange(cNext) { print("WATCH_NEXT") }
    else if isOrange(cVideo) { print("MAIN_VIDEO") }
    else if cTopLeftX.0 > 220 && cTopLeftX.1 > 220 && cTopLeftX.2 > 220 { print("INAPP_AD") }
    else if cDialogTop.0 > 235 && cDialogTop.1 > 235 && cDialogTop.2 > 235 { print("OPEN_APP_DIALOG") }
    else { print("UNKNOWN") }
    '
}

MAX_VIDEOS="${2:-10}"
videos_done=0

while [ "$videos_done" -lt "$MAX_VIDEOS" ]; do
    capture
    state=$(classify_screen)
    echo "[$(date +%H:%M:%S)] state=$state videos_done=$videos_done"

    case "$state" in
        BROWSE_5S)
            $ADB -s "$DEV" shell input tap 630 1410
            sleep 7
            $ADB -s "$DEV" shell monkey -p com.tencent.qqmusic -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
            sleep 3
            ;;
        WATCH_NEXT)
            videos_done=$((videos_done + 1))
            $ADB -s "$DEV" shell input tap 630 1595
            sleep 3
            ;;
        MAIN_VIDEO)
            videos_done=$((videos_done + 1))
            $ADB -s "$DEV" shell input tap 1060 1950
            sleep 3
            ;;
        EXIT_CONFIRM)
            $ADB -s "$DEV" shell input tap 630 1680
            sleep 8
            $ADB -s "$DEV" shell monkey -p com.tencent.qqmusic -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
            sleep 1
            $ADB -s "$DEV" shell input tap 1150 335
            sleep 1
            ;;
        AD_SCREEN)
            # Tap ad CTA (bottom area), wait 16s, return to QQ Music, close ad (1150, 335)
            $ADB -s "$DEV" shell input tap 630 2380
            sleep 16
            $ADB -s "$DEV" shell monkey -p com.tencent.qqmusic -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
            sleep 1
            $ADB -s "$DEV" shell input tap 1150 335
            sleep 3
            ;;
        INAPP_AD)
            $ADB -s "$DEV" shell input tap 80 200
            sleep 2
            ;;
        OPEN_APP_DIALOG)
            $ADB -s "$DEV" shell input tap 630 2270
            sleep 7
            $ADB -s "$DEV" shell monkey -p com.tencent.qqmusic -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
            sleep 3
            ;;
        *)
            echo "Stopping on unknown/completed screen; check $TMP_PNG"
            break
            ;;
    esac
done
echo "Loop finished (videos_done=$videos_done)."
