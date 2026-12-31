@preconcurrency import AVFoundation
import SwiftUI

struct CameraPreviewLayerView: UIViewRepresentable {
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

struct CameraViewfinderOverlay: View {
    @Bindable var appState: AppState
    @State private var dragOffset: CGSize = .zero
    @State private var baseOffset: CGSize = CGSize(width: -16, height: -84)

    private var size: CGFloat {
        CGFloat(max(1, min(appState.screenLab.viewfinderSize, 200)))
    }

    private var isMicro: Bool {
        size <= 10
    }

    var body: some View {
        GeometryReader { geo in
            let height = isMicro ? size : size * 1.25
            let effectiveOpacity = max(0.02, min(appState.screenLab.viewfinderOpacity, 1.0))
            let maxX: CGFloat = -6
            let minX: CGFloat = -(geo.size.width - size - 6)
            let maxY: CGFloat = -6
            let minY: CGFloat = -(geo.size.height - height - 6)

            let rawX = baseOffset.width + dragOffset.width
            let rawY = baseOffset.height + dragOffset.height
            let clampedX = min(max(rawX, minX), maxX)
            let clampedY = min(max(rawY, minY), maxY)

            ZStack(alignment: .bottomTrailing) {
                Color.clear
                    .allowsHitTesting(false)

                CameraPreviewLayerView(session: appState.cameraKeepAlive.session)
                    .frame(width: size, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: isMicro ? 0 : min(16, size * 0.2), style: .continuous))
                    .overlay {
                        if !isMicro && appState.screenLab.viewfinderShowBorder {
                            RoundedRectangle(cornerRadius: min(16, size * 0.2), style: .continuous)
                                .strokeBorder(Color.white.opacity(0.65), lineWidth: 1.5)
                        }
                    }
                    .overlay(alignment: .topLeading) {
                        if size >= 52 {
                            Circle()
                                .fill(appState.cameraKeepAlive.status.isActive ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                                .padding(6)
                        }
                    }
                    .shadow(color: isMicro ? .clear : .black.opacity(0.32), radius: 8, y: 4)
                    .opacity(effectiveOpacity)
                    .offset(x: clampedX, y: clampedY)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                baseOffset.width = min(max(baseOffset.width + value.translation.width, minX), maxX)
                                baseOffset.height = min(max(baseOffset.height + value.translation.height, minY), maxY)
                                dragOffset = .zero
                            }
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            appState.screenLab.viewfinderSize = isMicro ? 80 : 1
                        }
                    }
                    .accessibilityLabel("Camera viewfinder keeping outer screen active")
            }
        }
        .ignoresSafeArea(.keyboard)
    }
}
