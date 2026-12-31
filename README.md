# DuoBrowser

A native **iPhone Duo** SwiftUI browser app built for **iOS 27.1+** with:

- **Safari-style multi-tile browser** on the inner screen (choose **1, 2, 3, or 4 live `WKWebView` tiles** with focus ring, per-tile maximize/minimize, smart URL/search bar, favorites start page, and share sheet).
- **Zero-black-bar outer screen layout** when folded closed (full-bleed **466×678 pt** / **1398×2034 px** edge-to-edge using native iOS 27 scene lifecycle and `UILaunchScreen`).
- **ScreenLab** tab on the inner screen to customize what shows on the outer screen:
  - **Clock** (date, optional seconds, custom greeting)
  - **Banner** (custom headline, subtitle, font scale)
  - **Ambient** (animated gradient themes + caption)
  - **Photo** (`PhotosPicker` fill/fit + overlay caption)
  - **Web** (render any live URL on the outer display)
  - **Focus** (interactive tap counter with reset)
  - Themes, custom colors, dimmer slider, corner badge toggle, and a live **466:678** preview.
- **Outer screen stays on while unfolded** via Apple's iOS 27.1+ `CameraCaptureAccessory` API paired with an adjustable inner-screen `AVCaptureVideoPreviewLayer` viewfinder that you can shrink all the way down to **1 pt** (nearly invisible) and drag anywhere.

## Requirements

- **Xcode 27.1+** (built & verified on Xcode 27.2 / iOS 27.2 SDK)
- **iPhone Duo** (physical device or iPhone Duo simulator in Xcode)
- iOS 27.1+ (for `CameraCaptureAccessory` dual-display support)

## Setup & Run

1. Open `DuoBrowser.xcodeproj` in Xcode.
2. Select the **DuoBrowser** target → **Signing & Capabilities**.
3. Pick your Apple Developer **Team** and change the **Bundle Identifier** from `com.example.duobrowser` to something unique (e.g., `com.yourname.duobrowser`).
4. Select your **iPhone Duo** (device or simulator) and press **Run** (`⌘R`).
5. Grant **Camera** permission when prompted so iOS enables the `CameraCaptureAccessory` outer-display bridge while unfolded.

## How the Unfolded Outer Screen Works

On iOS 27.1+, Apple restricts simultaneous outer-display illumination while the iPhone Duo is unfolded to `CameraCaptureAccessory` with an active camera session and preview viewfinder.

- DuoBrowser keeps a lightweight `AVCaptureVideoPreviewLayer` mounted across the inner workspace.
- In **ScreenLab → Inner Viewfinder Size**, you can adjust its size from **1 pt** up to **180 pt**, lower its opacity down to **2%**, toggle its border, drag it anywhere (clamped safely inside the screen), or **double-tap** it to toggle between **1 pt** and **80 pt**.
- When the iPhone Duo is folded closed, your ScreenLab design fills the outer screen edge-to-edge with no camera session required. Tap the corner **Browser** button to switch to compact single-pane Safari anytime.

## Price chart

Choose **Outer On → Price Chart → Show Chart** or select **Chart** in ScreenLab. BTC/USD opens on a 24-hour line chart by default. Choose BTC, ETH, SOL, XRP or DOGE, toggle candlesticks, or enable **Cycle Coins** for a 30-second rotation.

The chart uses [Coinbase Exchange candles](https://docs.cdp.coinbase.com/api-reference/exchange-api/rest-api/products/get-product-candles) with no account. It shows the latest candle close and change from the first candle’s open. The dashed line marks the last close. The high and low cover the selected range. The timestamp beside Coinbase is the last successful fetch. While the app remains in memory, returning to a previously loaded coin and range shows its last chart during refresh. Failed refreshes and cached results older than 90 seconds show a delay warning. The newest candle can still change. Data may be delayed or incomplete.

| Range | Bucket | Expected bars |
| --- | --- | --- |
| 1H | 1 minute | 60 |
| 24H | 15 minutes | 96 |
| 7D | 1 hour | 168 |
| 30D | 6 hours | 120 |

Check the cover by switching from BTC to SOL and changing the range. Confirm the label and prices update together, candlesticks fit the plot and a failed refresh marks previous data as delayed. Check the next coin appears after 30 seconds with cycling enabled. Switch back to the first pair offline and verify its cached chart appears with a delay warning. An uncached pair should show no prices until it loads.

## Floating BTC chart

On supported devices, **Float BTC** opens a separate 24-hour BTC/USD line chart in Picture in Picture on the inner screen. Use **Stop BTC** or the system close control to end it. The chart uses public candle data. It does not display or record the camera. To check background refresh, compare the displayed fetch time before and after a minute in another app.

## Cover dashboards

Choose **Cover Design** in the browser status menu or open **ScreenLab → Display Mode**.

- **Crypto** fetches public BTC, ETH and SOL spot prices in USD from Coinbase about once a minute while active. The timestamp is the fetch time. If a refresh fails, the previous set is marked stale. No account is needed.
- **World** displays local times and weekdays for New York, London, Tokyo and Sydney.
- **Timer** shows a silent countdown. Pick 5, 15, 25 or 60 minutes in ScreenLab. Switching modes leaves the deadline intact. Reset clears it.

To check the dashboards, confirm all three prices fit in landscape, compare the weekdays across midnight in World, and start a five-minute timer. Switch away and back after a minute and confirm roughly four minutes remain.

## Cover shortcuts

Use the status menu beside the tile controls to pause the camera, change designs, or select **Show Pump.fun**. This loads the public website in Web mode and replaces the saved Web URL. Anything on the cover is visible to people facing you. Sign-in and any site agreements are up to you.

For device testing, launch with `--pump-cover` to save that preset and `--prevent-auto-lock` to enable the corresponding setting. Relaunch without arguments to verify both choices persist. Switch designs in the menu and return to Web to check the saved URL.

## TradingView and sign-in privacy

Use **Outer On → TradingView → Open Inside** for the TradingView website in the active tile. Inner tiles share persistent website data. The cover Web view has its own temporary session. Previous builds used the inner store for both, so previously saved website data can still exist in the browser. WebKit upgrades HTTP navigation to HTTPS and fails if the upgrade fails.

To display a list, use **Share list** in TradingView, then **TradingView → Set Cover Watchlist** in the browser menu. Anyone with the link can view it. The app saves the URL locally. **Forget Watchlist** clears the shortcut. Disable sharing in TradingView to revoke the link. Keep private lists inside.

To check the shortcut, paste a shared HTTPS watchlist URL and confirm the cover loads without an inner login. Switch to Pump.fun and back using **Show Saved Watchlist**. Check that a non-TradingView domain, a sign-in URL, and an HTTP link cannot be saved through the shortcut.

## Camera multitasking

With the Duo unfolded and the camera running, check **ScreenLab → Camera multitasking**. DuoBrowser asks for multitasking camera access only when the capture session reports support. An enabled result describes the camera session. iOS still decides whether to present the cover.

To test, leave the chart visible outside and place DuoBrowser alongside another app if the device offers that layout. Narrow the browser window, focus the other app, and check the chart timestamp after a minute. Test folding separately to confirm the camera stops. Going Home or covering DuoBrowser completely backgrounds the app and stops capture. There is no background chart or video-call mode.

## Rotation check

Choose **Outer On → Lock Cover Rotation** to hold the current cover angle across turns, folds and relaunches. **Locked Angle** changes that angle manually. Turn the lock off to resume following the inner screen with your previous corrections.

The unfolded cover uses a portrait-only accessory window. In automatic mode, its content follows the inner window’s resolved orientation. Choose **Outer On → Cover Rotation** to correct the current layout in quarter turns. If the top of the letters points right, select **90° Left**. Portrait and landscape corrections are saved separately. Select **Automatic** to reset the current layout.

With Lock Cover Rotation on and Locked Angle set to Upright, turn the phone both ways while the inner screen rotates. Verify the cover stays upright relative to the camera cutout. Watch the entire transition and check for a brief turn or snap back. Confirm the chart loads and refreshes while the cover is visible. Unlock and rotate to each landscape direction. From the opposite side, check that text is upright and fills the cover. Test a 180-degree turn, fold and reopen, then check Web scrolling and the Focus buttons for alignment.

## Checking the unfolded display

1. Unfold the Duo, open ScreenLab, and allow camera access. Check that **Camera Bridge** shows **Session Active** and the cover shows the selected design.
2. Turn on **Prevent Auto-Lock** and wait past your usual Auto-Lock interval. Both screens should remain awake. This setting defaults to off because it keeps the phone unlocked and uses extra battery.
3. Turn off **Keep On While Unfolded**. Check that the camera returns to standby and Auto-Lock works normally.
4. Turn it back on, then fold the phone or switch apps. The camera should stop. Return to DuoBrowser unfolded and verify the cover resumes.

## Project Structure

```text
DuoBrowser/
├── DuoBrowserApp.swift
├── Info.plist
├── Assets.xcassets/
├── Models/
│   ├── AppState.swift
│   ├── BrowserTab.swift
│   └── ScreenLabConfig.swift
├── Services/
│   └── CameraKeepAliveService.swift
└── Views/
    ├── BrowserTileView.swift
    ├── CameraViewfinderOverlay.swift
    ├── ClosedOuterView.swift
    ├── ContentView.swift
    ├── InnerBrowserView.swift
    ├── OuterScreenCanvas.swift
    ├── SafariAddressBar.swift
    ├── ScreenLabView.swift
    └── WebViewContainer.swift
```

## Notes

- Free Apple Developer profiles allow up to **3 sideloaded apps** per device. If installation fails with a profile limit error, remove an unused sideloaded app on your Duo first.
- All ScreenLab settings and custom photos are stored locally on-device (`UserDefaults` + app `Documents` directory).
