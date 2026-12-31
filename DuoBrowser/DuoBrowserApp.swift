import SwiftUI

@main
struct DuoBrowserApp: App {
    init() {
        if let raw = ProcessInfo.processInfo.environment["COVER_LANDSCAPE_TURNS"],
           let turns = Int(raw), (0...3).contains(turns) {
            UserDefaults.standard.set(turns, forKey: "coverLandscapeTurns")
        }
        if ProcessInfo.processInfo.arguments.contains("--lock-cover-upright") {
            UserDefaults.standard.set(0, forKey: "fixedCoverTurns")
        }
        if ProcessInfo.processInfo.arguments.contains("--prevent-auto-lock") {
            UserDefaults.standard.set(true, forKey: "preventAutoLock")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
