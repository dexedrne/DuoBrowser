#if os(iOS)
@preconcurrency import AVFoundation
import SwiftUI

public extension View {
    /// Attach once per main window. Pass only content safe to show to bystanders.
    @MainActor @ViewBuilder
    func duoCover<Cover: View>(_ session: DuoCoverSession, enabled: Bool,
                               background: UIColor = .black, interactive: Bool = false,
                               showsPreview: Bool = true, @ViewBuilder content: () -> Cover) -> some View {
        if #available(iOS 27.1, *) {
            modifier(CoverModifier(session: session, enabled: enabled, background: background,
                                   interactive: interactive, showsPreview: showsPreview, cover: content()))
        } else {
            self
        }
    }
}

@available(iOS 27.1, *)
private struct CoverModifier<Cover: View>: ViewModifier {
    let session: DuoCoverSession
    let enabled: Bool
    let background: UIColor
    let interactive: Bool
    let showsPreview: Bool
    let cover: Cover
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var width

    private var needsCamera: Bool {
        CoverPolicy.needsCamera(
            enabled: enabled, unfolded: UIDevice.current.userInterfaceIdiom == .phone && (width == .regular || session.regularDisplay),
            phase: phase == .active ? .active : phase == .inactive ? .inactive : .background,
            multitasking: session.multitaskingEnabled == true, running: session.status.isActive
        )
    }

    func body(content: Content) -> some View {
        content
            .background(DisplaySizeReader { session.regularDisplay = $0 })
            .background {
                if enabled {
                    CoverRegistration(session: session, background: background, interactive: interactive,
                                      page: AnyView(cover), enabled: needsCamera)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if showsPreview && needsCamera {
                    DuoViewfinder(session)
                        .frame(width: 64, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding()
                }
            }
            .task(id: needsCamera) {
                if needsCamera { await session.start() } else { session.stop() }
            }
            .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.wasInterruptedNotification, object: session.session)) { _ in
                if needsCamera { session.status = .unavailable("Camera interrupted") }
            }
            .onReceive(NotificationCenter.default.publisher(for: AVCaptureSession.interruptionEndedNotification, object: session.session)) { _ in
                if needsCamera && session.session.isRunning { session.status = .active }
            }
            .onDisappear { session.stop() }
    }
}

@MainActor @Observable
private final class CoverFeed {
    weak var window: UIWindow?
    var background: UIColor = .black
    var interactive = false
    var page: AnyView?
    var active = false
}

private struct CoverContent: View {
    let feed: CoverFeed
    var body: some View {
        feed.page.environment(\.scenePhase, feed.active ? .active : .inactive)
    }
}

@available(iOS 27.1, *)
private struct CoverRegistration: UIViewControllerRepresentable {
    let session: DuoCoverSession
    let background: UIColor
    let interactive: Bool
    let page: AnyView
    let enabled: Bool

    func makeUIViewController(context: Context) -> Controller {
        let controller = Controller()
        controller.view.backgroundColor = .clear
        controller.view.isUserInteractionEnabled = false
        let configuration = UISceneConfiguration(name: nil, sessionRole: .windowCameraCaptureAccessory)
        configuration.delegateClass = CoverDelegate.self
        controller.session = session
        controller.registration = controller.registerSceneAccessory(
            .cameraCapture(sceneConfiguration: configuration, userInfo: controller.feed)
        )
        return controller
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        let feed = controller.feed
        feed.page = enabled ? page : nil
        feed.active = enabled && session.status.isActive
        feed.interactive = interactive
        feed.window?.isUserInteractionEnabled = interactive
        if feed.background != background {
            feed.background = background
            let root = feed.window?.rootViewController
            for surface in [feed.window, root?.view, root?.children.first?.view].compactMap({ $0 }) {
                surface.backgroundColor = background
            }
        }
        controller.registration?.isEnabled = enabled
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.feed.page = nil
        if let registration = controller.registration { controller.unregisterSceneAccessory(registration) }
        controller.session?.isAccessoryAvailable = false
    }

    final class Controller: UIViewController {
        let feed = CoverFeed()
        weak var session: DuoCoverSession?
        var registration: UISceneAccessoryRegistration? {
            didSet { setNeedsUpdateProperties() }
        }

        override func updateProperties() {
            super.updateProperties()
            let available = registration?.isAvailable ?? false
            if session?.isAccessoryAvailable != available { session?.isAccessoryAvailable = available }
        }
    }
}

@available(iOS 27.1, *)
private final class CoverHost: UIViewController {
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
    override var prefersInterfaceOrientationLocked: Bool { true }

    override var prefersStatusBarHidden: Bool { true }

    func install(_ feed: CoverFeed) {
        let child = UIHostingController(rootView: CoverContent(feed: feed).ignoresSafeArea())
        child.safeAreaRegions = []
        for surface in [view, child.view].compactMap({ $0 }) {
            surface.backgroundColor = feed.background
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
        let angle = CoverPolicy.angle(x: right.x - origin.x, y: right.y - origin.y)
        UIView.performWithoutAnimation {
            canvas.bounds = fixed.bounds
            canvas.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            canvas.transform = CGAffineTransform(rotationAngle: angle)
        }
    }
}

@available(iOS 27.1, *)
private final class CoverDelegate: NSObject, UIWindowSceneDelegate {
    var window: UIWindow?

    func supportedInterfaceOrientations(for windowScene: UIWindowScene) -> UIInterfaceOrientationMask {
        .portrait
    }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene,
              let feed = connectionOptions.sceneAccessoryUserInfo as? CoverFeed else { return }
        let window = UIWindow(windowScene: scene)
        window.backgroundColor = feed.background
        window.isOpaque = true
        let host = CoverHost()
        window.rootViewController = host
        host.install(feed)
        feed.window = window
        window.isUserInteractionEnabled = feed.interactive
        self.window = window
        window.isHidden = false
    }
}

@available(iOS 27.1, *)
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
#endif
