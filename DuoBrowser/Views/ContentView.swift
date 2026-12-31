import SwiftUI

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var appState = AppState()

    var body: some View {
        Group {
            if #available(iOS 27.1, *) {
                adaptiveRoot
                    .sceneAccessory {
                        CameraCaptureAccessory(
                            isEnabled: Bindable(appState.screenLab).isOuterScreenEnabled
                        ) {
                            OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
                                .ignoresSafeArea()
                        }
                        .onAvailabilityChange { isAvailable in
                            appState.screenLab.isAccessoryAvailable = isAvailable
                        }
                    }
            } else {
                adaptiveRoot
            }
        }
    }

    @ViewBuilder
    private var adaptiveRoot: some View {
        if horizontalSizeClass == .compact {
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
        .task {
            if appState.screenLab.isOuterScreenEnabled && appState.screenLab.keepAliveCameraRequested {
                await appState.cameraKeepAlive.start()
            }
        }
    }
}
