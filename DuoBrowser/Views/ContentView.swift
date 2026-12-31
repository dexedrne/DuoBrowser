import DuoCoverKit
import SwiftUI

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var appState = AppState()

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preventAutoLock") private var preventAutoLock = false

    private var onInnerDisplay: Bool {
        horizontalSizeClass == .regular || appState.cameraKeepAlive.regularDisplay
    }

    private var keepAwake: Bool {
        scenePhase == .active && preventAutoLock && onInnerDisplay &&
        appState.cameraKeepAlive.isAccessoryAvailable && appState.cameraKeepAlive.status.isActive
    }

    var body: some View {
        adaptiveRoot
            .duoCover(appState.cameraKeepAlive,
                      enabled: onInnerDisplay && appState.screenLab.isOuterScreenEnabled && appState.screenLab.keepAliveCameraRequested,
                      background: OuterScreenCanvas.chartBackground, interactive: true, showsPreview: false) {
                OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
            }
            .onChange(of: keepAwake, initial: true) { _, enabled in
                UIApplication.shared.isIdleTimerDisabled = enabled
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    @ViewBuilder
    private var adaptiveRoot: some View {
        if !onInnerDisplay {
            ClosedOuterView(appState: appState)
        } else {
            innerWorkspace
        }
    }

    private var innerWorkspace: some View {
        ZStack {
            TabView(selection: $appState.innerTab) {
                Tab(InnerWorkspaceTab.browser.label, systemImage: InnerWorkspaceTab.browser.symbol, value: .browser) {
                    InnerBrowserView(appState: appState)
                }
                Tab(InnerWorkspaceTab.screenLab.label, systemImage: InnerWorkspaceTab.screenLab.symbol, value: .screenLab) {
                    ScreenLabView(appState: appState)
                }
            }

            if appState.screenLab.isOuterScreenEnabled && appState.screenLab.keepAliveCameraRequested {
                CameraViewfinderOverlay(appState: appState)
            }
        }
    }
}
