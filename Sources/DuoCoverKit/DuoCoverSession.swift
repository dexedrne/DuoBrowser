#if os(iOS)
@preconcurrency import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
public final class DuoCoverSession {
    public init() {}

    public internal(set) var regularDisplay = false
    public internal(set) var isAccessoryAvailable = false

    public enum Status: Equatable {
        case standby
        case active
        case unavailable(String)
        case denied

        public var label: String {
            switch self {
            case .standby: "Standby"
            case .active: "Session Active"
            case .unavailable(let reason): reason
            case .denied: "Permission Denied"
            }
        }

        public var isActive: Bool {
            if case .active = self { return true }
            return false
        }
    }

    public internal(set) var status: Status = .standby
    public private(set) var multitaskingEnabled: Bool?
    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private static let sessionQueue = DispatchQueue(label: "DuoCoverKit.camera")

    func start() async {
        guard let purpose = Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String,
              !purpose.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = .unavailable("Missing camera usage description")
            return
        }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(for: .video) else {
            status = .unavailable("No camera on device")
            return
        }

        let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
        switch authStatus {
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            guard !Task.isCancelled else { return }
            if !granted {
                status = .denied
                return
            }
        case .denied, .restricted:
            status = .denied
            return
        case .authorized:
            break
        @unknown default:
            break
        }

        let captureSession = session
        guard !Task.isCancelled else { return }
        let result: Bool = await withCheckedContinuation { continuation in
            Self.sessionQueue.async {
                if captureSession.inputs.isEmpty {
                    captureSession.beginConfiguration()
                    captureSession.automaticallyConfiguresApplicationAudioSession = false
                    if captureSession.canSetSessionPreset(.low) { captureSession.sessionPreset = .low }
                    do {
                        let input = try AVCaptureDeviceInput(device: device)
                        guard captureSession.canAddInput(input) else {
                            captureSession.commitConfiguration()
                            continuation.resume(returning: false)
                            return
                        }
                        captureSession.addInput(input)
                        captureSession.commitConfiguration()
                    } catch {
                        captureSession.commitConfiguration()
                        continuation.resume(returning: false)
                        return
                    }
                }
                if !captureSession.isRunning {
                    if captureSession.isMultitaskingCameraAccessSupported {
                        captureSession.isMultitaskingCameraAccessEnabled = true
                    }
                    captureSession.startRunning()
                }
                continuation.resume(returning: captureSession.isRunning && !captureSession.isInterrupted)
            }
        }

        guard !Task.isCancelled else { return }
        multitaskingEnabled = captureSession.isMultitaskingCameraAccessEnabled
        status = result ? .active : .unavailable("Camera unavailable")
    }

    func stop() {
        let captureSession = session
        Self.sessionQueue.async {
            if captureSession.isRunning {
                captureSession.stopRunning()
            }
        }
        status = .standby
    }
}
#endif
