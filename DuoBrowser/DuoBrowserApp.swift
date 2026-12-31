import SwiftUI

@main
struct DuoBrowserApp: App {
    init() {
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
