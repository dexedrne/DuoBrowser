@preconcurrency import AVFoundation
import SwiftUI

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var regularDisplay = false
    @State private var appState = AppState()

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("preventAutoLock") private var preventAutoLock = false

    private var onInnerDisplay: Bool {
        horizontalSizeClass == .regular || regularDisplay
    }

    private var needsCamera: Bool {
        let visible = scenePhase == .active ||
            (scenePhase == .inactive && appState.cameraKeepAlive.multitaskingEnabled == true &&
             appState.cameraKeepAlive.status.isActive)
        return visible && onInnerDisplay &&
        appState.screenLab.isOuterScreenEnabled && appState.screenLab.keepAliveCameraRequested
    }

    private var keepAwake: Bool {
        scenePhase == .active && preventAutoLock && needsCamera && appState.screenLab.isAccessoryAvailable &&
        appState.cameraKeepAlive.status.isActive
    }

    var body: some View {
        adaptiveRoot
        .background(CoverRegistration(appState: appState))
        .background(SceneOrientationReader { orientation, regular in
            regularDisplay = regular
            if orientation != .unknown { appState.innerOrientation = orientation }
        })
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

// Own the accessory scene so UIKit never starts a second rotation behind SwiftUI.
private struct CoverRegistration: UIViewControllerRepresentable {
    let appState: AppState

    func makeUIViewController(context: Context) -> Controller {
        let controller = Controller()
        controller.view.backgroundColor = .clear
        controller.view.isUserInteractionEnabled = false
        let configuration = UISceneConfiguration(name: nil, sessionRole: .windowCameraCaptureAccessory)
        configuration.delegateClass = CoverDelegate.self
        controller.config = appState.screenLab
        controller.registration = controller.registerSceneAccessory(
            .cameraCapture(sceneConfiguration: configuration, userInfo: appState)
        )
        return controller
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.registration?.isEnabled = appState.screenLab.isOuterScreenEnabled
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        if let registration = controller.registration {
            controller.unregisterSceneAccessory(registration)
        }
    }

    final class Controller: UIViewController {
        var config: ScreenLabConfig?
        var registration: UISceneAccessoryRegistration? {
            didSet { setNeedsUpdateProperties() }
        }

        override func updateProperties() {
            super.updateProperties()
            let available = registration?.isAvailable ?? false
            if config?.isAccessoryAvailable != available {
                config?.isAccessoryAvailable = available
            }
        }
    }
}

private final class CoverHost<Content: View>: UIHostingController<Content> {
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var prefersInterfaceOrientationLocked: Bool { true }
}

private final class CoverDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?

    func supportedInterfaceOrientations(for windowScene: UIWindowScene) -> UIInterfaceOrientationMask {
        .portrait
    }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene,
              let state = connectionOptions.sceneAccessoryUserInfo as? AppState else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = CoverHost(rootView: AlignedCover(appState: state).ignoresSafeArea())
        self.window = window
        window.isHidden = false
    }
}

private struct AlignedCover: View {
    let appState: AppState
    @AppStorage("fixedCoverTurns") private var fixedTurns = -1
    @AppStorage("coverLandscapeTurns") private var landscapeTurns = 0
    @AppStorage("coverPortraitTurns") private var portraitTurns = 0

    var body: some View {
        GeometryReader { bounds in
            let turns = fixedTurns >= 0 ? fixedTurns : automaticCoverTurns(
                inner: appState.innerOrientation, landscape: landscapeTurns, portrait: portraitTurns
            )
            let swap = !turns.isMultiple(of: 2)
            OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
                // The auxiliary UIKit window can remain inactive while the inner scene is active.
                .environment(\.scenePhase, appState.cameraKeepAlive.status.isActive ? .active : .inactive)
                .frame(width: swap ? bounds.size.height : bounds.size.width,
                       height: swap ? bounds.size.width : bounds.size.height)
                .rotationEffect(.degrees(Double(turns) * 90))
                .position(x: bounds.size.width / 2, y: bounds.size.height / 2)
        }
    }
}

func automaticCoverTurns(inner: UIInterfaceOrientation, landscape: Int, portrait: Int) -> Int {
    // Opposite-facing displays reverse the landscape edges.
    let base = switch inner {
    case .landscapeRight: 3
    case .portraitUpsideDown: 2
    case .landscapeLeft: 1
    default: 0
    }
    return (base + (inner.isLandscape ? landscape : portrait)) % 4
}

private struct SceneOrientationReader: UIViewRepresentable {
    let report: (UIInterfaceOrientation, Bool) -> Void

    func makeUIView(context: Context) -> Reader { Reader() }

    func updateUIView(_ view: Reader, context: Context) {
        view.report = report
    }

    final class Reader: UIView {
        var report: ((UIInterfaceOrientation, Bool) -> Void)?
        private var observation: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            observation = window?.windowScene?.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor in
                    guard let self, let scene = self.window?.windowScene else { return }
                    let orientation = scene.effectiveGeometry.interfaceOrientation
                    // A narrow window on the inner screen can have compact traits.
                    self.report?(orientation, scene.screen.traitCollection.horizontalSizeClass == .regular)
                }
            }
        }
    }
}
