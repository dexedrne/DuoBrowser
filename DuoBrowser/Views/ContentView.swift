@preconcurrency import AVFoundation
import SwiftUI

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var appState = AppState()

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preventAutoLock") private var preventAutoLock = false

    private var needsCamera: Bool {
        scenePhase == .active && horizontalSizeClass == .regular &&
        appState.screenLab.isOuterScreenEnabled && appState.screenLab.keepAliveCameraRequested
    }

    private var keepAwake: Bool {
        preventAutoLock && needsCamera && appState.screenLab.isAccessoryAvailable &&
        appState.cameraKeepAlive.status.isActive
    }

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
        .task(id: needsCamera) {
            if needsCamera {
                await appState.cameraKeepAlive.start()
            } else {
                appState.cameraKeepAlive.stop()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.wasInterruptedNotification, object: appState.cameraKeepAlive.session)) { _ in
            if needsCamera { appState.cameraKeepAlive.status = .unavailable("Camera interrupted") }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.interruptionEndedNotification, object: appState.cameraKeepAlive.session)) { _ in
            if needsCamera && appState.cameraKeepAlive.session.isRunning {
                appState.cameraKeepAlive.status = .active
            }
        }
        .onChange(of: keepAwake, initial: true) { _, enabled in
            UIApplication.shared.isIdleTimerDisabled = enabled
        }
        .onDisappear {
            appState.cameraKeepAlive.stop()
            UIApplication.shared.isIdleTimerDisabled = false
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
    }
}
