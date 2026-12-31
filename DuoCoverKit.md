# DuoCoverKit 0.1.0

Show a score, chart or status panel on the outside of an unfolded iPhone Duo while your app runs inside. Each host app must integrate the package. It cannot mirror an unrelated installed app or keep the cover alive after you go Home.

## Try the demo

Open `Examples/CoverDemo/CoverDemo.xcodeproj` in Xcode 27.2, select your signing team and a unique bundle ID, then run CoverDemo. The score preview works on iOS 18 and later. The live cover requires Duo hardware running iOS 27.1 or later and camera permission.

Unfold the phone, turn on **Show score on cover** and change the score inside. Check that only the score card appears outside. Tilt both ways to check portrait alignment. Turn the switch off, fold the phone or go Home and check that camera use stops.

## Add it to your app

1. In Xcode, choose **File → Add Package Dependencies**. Enter `https://github.com/dexedrne/DuoBrowser.git` and select version `0.1.0`. For an extracted ZIP, choose **Add Local** and select the folder containing `Package.swift`.
2. Link **DuoCoverKit** to your iOS app target. Build with the iOS 27.1 SDK or newer.
3. Add `NSCameraUsageDescription` to the target's Info settings. Explain that the rear camera keeps the outer display active while the phone is unfolded. Enable `UIApplicationSupportsMultipleScenes` inside `UIApplicationSceneManifest`.
4. Attach the modifier once at the root of your main window. Keep the switch off until the user opts in.

```swift
import SwiftUI
import DuoCoverKit

struct GamePanel: View {
    @State private var cover = DuoCoverSession()
    @State private var enabled = false
    let score: Int

    var body: some View {
        VStack {
            if #available(iOS 27.1, *) {
                Toggle("Show score outside", isOn: $enabled)
                Text(cover.status.label)
            }
            Text("Score: \(score)")
        }
        .duoCover(cover, enabled: enabled) {
            Text("\(score)").font(.largeTitle).foregroundStyle(.white)
        }
    }
}
```

The cover uses a black background and ignores touches by default. Only send content safe for bystanders. The kit shows a local viewfinder and does not record or upload camera frames. If you provide your own visible `DuoViewfinder(cover)`, pass `showsPreview: false` to the modifier. Check `cover.isAccessoryAvailable` when diagnosing a missing display.

## UIKit

Copy `Examples/CoverDemo/UIKitScoreOverlay.swift` and the `ScoreCard` view from `CoverDemo.swift` into your target. In your view controller, keep a strong reference to the overlay created after the view loads. Update it on the main actor when the score or consent changes. Remove it when leaving the game.

```swift
let overlay = UIKitScoreOverlay(in: self)
overlay.update(score: score, enabled: playerEnabledCover)
// When leaving the game
overlay.remove()
```

## Check your build

Run `python3 Tools/check-cover /path/to/YourApp.app` on the built bundle. It checks the camera purpose, multiple scenes, iPhone family and platform. Run `swift test` on macOS for camera lifecycle and portrait angle tests. Hardware checks still require a Duo.

Extracted from [DuoBrowser](https://github.com/dexedrne/DuoBrowser), based on [oceandied/DuoBrowser](https://github.com/oceandied/DuoBrowser).
