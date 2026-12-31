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
    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "com.duobrowser.camera.keepalive")
    @ObservationIgnored private var isConfigured = false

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
        let configuredAlready = isConfigured
        let result: Result<Void, Error> = await withCheckedContinuation { continuation in
            sessionQueue.async {
                if !configuredAlready {
                    captureSession.beginConfiguration()
                    captureSession.sessionPreset = .low
                    do {
                        let input = try AVCaptureDeviceInput(device: device)
                        if captureSession.canAddInput(input) {
                            captureSession.addInput(input)
                        }
                        captureSession.commitConfiguration()
                    } catch {
                        captureSession.commitConfiguration()
                        continuation.resume(returning: .failure(error))
                        return
                    }
                }
                if !captureSession.isRunning {
                    captureSession.startRunning()
                }
                continuation.resume(returning: .success(()))
            }
        }

        switch result {
        case .success:
            isConfigured = true
            status = .active
        case .failure:
            status = .unavailable("Camera unavailable")
        }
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
