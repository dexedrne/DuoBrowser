#if os(iOS)
@preconcurrency import AVFoundation
import SwiftUI

/// An on-device camera preview for the host app's custom layout.
public struct DuoViewfinder: View {
    private let cover: DuoCoverSession

    public init(_ cover: DuoCoverSession) { self.cover = cover }

    public var body: some View {
        CameraPreviewLayerView(session: cover.session)
            .accessibilityLabel("Cover camera preview")
    }
}

private struct CameraPreviewLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.backgroundColor = .black
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        if uiView.previewLayer.session !== session {
            uiView.previewLayer.session = session
        }
    }

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }

        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

#endif
