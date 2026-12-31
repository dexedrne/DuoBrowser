@preconcurrency import AVFoundation
import Foundation
import Observation

@MainActor
@Observable
final class CameraKeepAliveService {
    enum Status: Equatable {
        case standby
        case active
        case unavailable(String)
        case denied

        var label: String {
            switch self {
            case .standby: "Standby"
            case .active: "Session Active"
            case .unavailable(let reason): reason
            case .denied: "Permission Denied"
            }
        }

        var isActive: Bool {
            if case .active = self { return true }
            return false
        }
    }

    var status: Status = .standby
    private(set) var multitaskingEnabled: Bool?
    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "com.duobrowser.camera.keepalive")

    func start() async {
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
            sessionQueue.async {
                if captureSession.inputs.isEmpty {
                    captureSession.beginConfiguration()
                    captureSession.sessionPreset = .low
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
        sessionQueue.async {
            if captureSession.isRunning {
                captureSession.stopRunning()
            }
        }
        status = .standby
    }
}
