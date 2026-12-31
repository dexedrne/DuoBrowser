import Foundation
import Observation

enum InnerWorkspaceTab: String, CaseIterable, Identifiable {
    case browser
    case screenLab

    var id: String { rawValue }

    var label: String {
        switch self {
        case .browser: "Browser"
        case .screenLab: "ScreenLab"
        }
    }

    var symbol: String {
        switch self {
        case .browser: "safari"
        case .screenLab: "rectangle.on.rectangle.angled"
        }
    }
}

@MainActor
@Observable
final class AppState {
    var innerTab: InnerWorkspaceTab = .browser
    var tileCount: Int = 2
    var activeTileID: Int = 0
    var maximizedTileID: Int? = nil
    var splitTwoVertically: Bool = false

    // When device is folded/closed, user can toggle between ScreenLab cover display and compact Safari
    var closedShowsBrowserOverride: Bool = false

    var tiles: [BrowserTileModel] = [
        BrowserTileModel(id: 0, initialURL: "https://www.apple.com"),
        BrowserTileModel(id: 1, initialURL: "https://www.wikipedia.org"),
        BrowserTileModel(id: 2, initialURL: "https://news.ycombinator.com"),
        BrowserTileModel(id: 3, initialURL: "https://github.com")
    ]

    let screenLab = ScreenLabConfig()
    let cameraKeepAlive = CameraKeepAliveService()

    var activeTile: BrowserTileModel {
        let index = max(0, min(activeTileID, tiles.count - 1))
        return tiles[index]
    }

    var visibleTiles: [BrowserTileModel] {
        Array(tiles.prefix(max(1, min(tileCount, 4))))
    }

    func setTileCount(_ count: Int) {
        let clamped = max(1, min(count, 4))
        tileCount = clamped
        maximizedTileID = nil
        if activeTileID >= clamped {
            activeTileID = clamped - 1
        }
    }

    func toggleMaximize(tileID: Int) {
        if maximizedTileID == tileID {
            maximizedTileID = nil
        } else {
            activeTileID = tileID
            maximizedTileID = tileID
        }
    }

    func setOuterScreenEnabled(_ enabled: Bool) {
        screenLab.isOuterScreenEnabled = enabled
        if !enabled {
            cameraKeepAlive.stop()
        } else if screenLab.keepAliveCameraRequested {
            Task { await cameraKeepAlive.start() }
        }
    }

    func setCameraKeepAliveRequested(_ requested: Bool) {
        screenLab.keepAliveCameraRequested = requested
        if requested && screenLab.isOuterScreenEnabled {
            Task { await cameraKeepAlive.start() }
        } else {
            cameraKeepAlive.stop()
        }
    }
}
