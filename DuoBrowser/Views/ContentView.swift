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
                            AlignedCover(appState: appState)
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
                .background(SceneOrientationReader { appState.innerOrientation = $0 })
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

private struct AlignedCover: View {
    let appState: AppState
    @AppStorage("coverLandscapeTurns") private var landscapeTurns = 0
    @AppStorage("coverPortraitTurns") private var portraitTurns = 0
    @State private var coverOrientation: UIInterfaceOrientation = .unknown

    var body: some View {
        GeometryReader { bounds in
            let inner = appState.innerOrientation
            let adjustment = inner.isLandscape ? landscapeTurns : portraitTurns
            let turns = (coverTurns(inner: inner, cover: coverOrientation) + adjustment) % 4
            let swap = !turns.isMultiple(of: 2)
            OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
                .frame(width: swap ? bounds.size.height : bounds.size.width,
                       height: swap ? bounds.size.width : bounds.size.height)
                .rotationEffect(.degrees(Double(turns) * 90))
                .position(x: bounds.size.width / 2, y: bounds.size.height / 2)
        }
        .background(SceneOrientationReader { coverOrientation = $0 })
    }
}

private func coverTurns(inner: UIInterfaceOrientation, cover: UIInterfaceOrientation) -> Int {
    func turns(_ orientation: UIInterfaceOrientation) -> Int? {
        switch orientation {
        case .portrait: 0
        case .landscapeRight: 1
        case .portraitUpsideDown: 2
        case .landscapeLeft: 3
        default: nil
        }
    }
    guard let front = turns(inner), let back = turns(cover) else { return 0 }
    // The displays face opposite directions, so their landscape edges are reversed.
    return (8 - front - back) % 4
}

private struct SceneOrientationReader: UIViewRepresentable {
    let report: (UIInterfaceOrientation) -> Void

    func makeUIView(context: Context) -> Reader { Reader() }

    func updateUIView(_ view: Reader, context: Context) {
        view.report = report
    }

    final class Reader: UIView {
        var report: ((UIInterfaceOrientation) -> Void)?
        private var observation: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            observation = window?.windowScene?.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor in
                    guard let self, let scene = self.window?.windowScene else { return }
                    let orientation = scene.effectiveGeometry.interfaceOrientation
                    if orientation != .unknown { self.report?(orientation) }
                }
            }
        }
    }
}
