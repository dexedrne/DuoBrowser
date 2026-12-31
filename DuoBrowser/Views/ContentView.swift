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
        .background(DisplaySizeReader { regularDisplay = $0 })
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

private final class CoverHost: UIViewController {
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var prefersInterfaceOrientationLocked: Bool { true }

    func install(_ state: AppState) {
        let child = UIHostingController(rootView: CoverContent(appState: state).ignoresSafeArea())
        child.safeAreaRegions = []
        for surface in [view, child.view].compactMap({ $0 }) {
            surface.backgroundColor = OuterScreenCanvas.chartBackground
            surface.isOpaque = true
            surface.clipsToBounds = true
        }
        addChild(child)
        view.addSubview(child.view)
        child.didMove(toParent: self)
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        guard let screen = view.window?.windowScene?.screen, let canvas = children.first?.view else { return }
        // Map the physical cover's top edge into the window even when UIKit rotates the scene.
        let fixed = screen.fixedCoordinateSpace
        let origin = view.convert(CGPoint.zero, from: fixed)
        let right = view.convert(CGPoint(x: 1, y: 0), from: fixed)
        let angle = atan2(right.y - origin.y, right.x - origin.x)
        // Intermediate window sizes can expose a strip behind the chart during rotation.
        canvas.bounds = fixed.bounds
        canvas.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
        canvas.transform = CGAffineTransform(rotationAngle: angle)
    }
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
        window.backgroundColor = OuterScreenCanvas.chartBackground
        window.isOpaque = true
        let host = CoverHost()
        window.rootViewController = host
        host.install(state)
        self.window = window
        window.isHidden = false
    }
}

private struct CoverContent: View {
    let appState: AppState

    var body: some View {
        OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
            .environment(\.scenePhase, appState.cameraKeepAlive.status.isActive ? .active : .inactive)
    }
}

private struct DisplaySizeReader: UIViewRepresentable {
    let report: (Bool) -> Void

    func makeUIView(context: Context) -> Reader { Reader() }

    func updateUIView(_ view: Reader, context: Context) {
        view.report = report
    }

    final class Reader: UIView {
        var report: ((Bool) -> Void)?
        private var observation: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            observation = window?.windowScene?.observe(\.effectiveGeometry, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor in
                    guard let self, let scene = self.window?.windowScene else { return }
                    // A narrow window on the inner screen can have compact traits.
                    self.report?(scene.screen.traitCollection.horizontalSizeClass == .regular)
                }
            }
        }
    }
}
