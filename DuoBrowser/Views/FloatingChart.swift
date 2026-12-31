import AVKit
import Charts
import SwiftUI

struct FloatingChartButton: View {
    @State private var player = ChartPlayer()

    var body: some View {
        if AVPictureInPictureController.isPictureInPictureSupported() {
            Button {
                player.toggle()
            } label: {
                Label(player.running ? "Stop BTC" : "Float BTC", systemImage: player.running ? "pip.exit" : "pip.enter")
                    .font(.caption.bold())
            }
            .background(ChartSource(layer: player.layer).allowsHitTesting(false))
            .alert("Floating chart", isPresented: Binding(
                get: { player.message != nil },
                set: { if !$0 { player.message = nil } }
            )) { Button("OK") {} } message: { Text(player.message ?? "") }
            .task {
                if ProcessInfo.processInfo.arguments.contains("--test-chart-pip") {
                    try? await Task.sleep(for: .seconds(2))
                    if !Task.isCancelled && !player.running { player.toggle() }
                }
            }
        }
    }
}

private struct ChartSource: UIViewRepresentable {
    let layer: AVSampleBufferDisplayLayer
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.layer.addSublayer(layer)
        return view
    }
    func updateUIView(_ view: UIView, context: Context) {
        layer.frame = CGRect(x: 0, y: 0, width: 2, height: 1)
    }
}

@MainActor @Observable
private final class ChartPlayer: NSObject, @preconcurrency AVPictureInPictureControllerDelegate, @preconcurrency AVPictureInPictureSampleBufferPlaybackDelegate {
    let layer = AVSampleBufferDisplayLayer()
    private(set) var running = false
    var message: String?
    private var controller: AVPictureInPictureController?
    private var stream: Task<Void, Never>?
    private var paused = false
    private var previousAudio: (AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)?

    func toggle() {
        if let controller {
            if controller.isPictureInPictureActive { controller.stopPictureInPicture() }
            else { finish() }
            return
        }
        let audio = AVAudioSession.sharedInstance()
        previousAudio = (audio.category, audio.mode, audio.categoryOptions)
        do {
            try audio.setCategory(.playback, mode: .moviePlayback, options: .mixWithOthers)
            try audio.setActive(true)
        } catch {
            finish(error.localizedDescription)
            return
        }
        let source = AVPictureInPictureController.ContentSource(sampleBufferDisplayLayer: layer, playbackDelegate: self)
        let pip = AVPictureInPictureController(contentSource: source)
        pip.delegate = self
        pip.requiresLinearPlayback = true
        controller = pip
        running = true
        paused = false
        stream = Task { [weak self] in
            guard let self else { return }
            var rows: [Candle] = []
            var fetched: Date?
            var failed = false
            while !Task.isCancelled {
                if !paused {
                    do {
                        rows = try await PriceChart.bitcoinDay()
                        fetched = Date()
                        failed = false
                    } catch { failed = true }
                    guard !Task.isCancelled else { return }
                    guard let fetched else { finish("BTC prices are unavailable. Try again shortly."); return }
                    guard display(BitcoinFrame(rows: rows, fetched: fetched, failed: failed)) else {
                        finish("Couldn’t render the chart.")
                        return
                    }
                    if !pip.isPictureInPictureActive {
                        for _ in 0..<40 {
                            if pip.isPictureInPicturePossible { break }
                            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                        }
                        guard pip.isPictureInPicturePossible else {
                            finish("Picture in Picture isn’t available right now.")
                            return
                        }
                        pip.startPictureInPicture()
                    }
                }
                do { try await Task.sleep(for: .seconds(paused ? 1 : 60)) } catch { return }
            }
        }
    }

    private func display(_ chart: BitcoinFrame) -> Bool {
        let renderer = ImageRenderer(content: chart)
        renderer.scale = 2
        guard let image = renderer.cgImage else { return false }
        var buffer: CVPixelBuffer?
        guard CVPixelBufferCreate(nil, image.width, image.height, kCVPixelFormatType_32BGRA,
                                  [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &buffer) == kCVReturnSuccess,
              let buffer, CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess else { return false }
        let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: image.width, height: image.height,
                                bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        CVPixelBufferUnlockBaseAddress(buffer, [])
        guard context != nil else { return false }
        var format: CMVideoFormatDescription?
        var sample: CMSampleBuffer?
        var timing = CMSampleTimingInfo(duration: CMTime(seconds: 60, preferredTimescale: 600),
                                        presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()),
                                        decodeTimeStamp: .invalid)
        guard CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: buffer, formatDescriptionOut: &format) == noErr,
              let format, CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: buffer,
                formatDescription: format, sampleTiming: &timing, sampleBufferOut: &sample) == noErr, let sample else { return false }
        sample.sampleAttachments[0][.displayImmediately] = true
        layer.sampleBufferRenderer.enqueue(sample)
        return true
    }

    private func finish(_ error: String? = nil) {
        stream?.cancel()
        stream = nil
        controller?.delegate = nil
        controller = nil
        layer.sampleBufferRenderer.flush()
        running = false
        message = error
        if let (category, mode, options) = previousAudio {
            let audio = AVAudioSession.sharedInstance()
            try? audio.setActive(false, options: .notifyOthersOnDeactivation)
            try? audio.setCategory(category, mode: mode, options: options)
            previousAudio = nil
        }
    }

    func pictureInPictureControllerDidStopPictureInPicture(_ controller: AVPictureInPictureController) { finish() }
    func pictureInPictureController(_ controller: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
        finish(error.localizedDescription)
    }
    func pictureInPictureController(_ controller: AVPictureInPictureController, setPlaying playing: Bool) {
        paused = !playing
        controller.invalidatePlaybackState()
    }
    func pictureInPictureControllerIsPlaybackPaused(_ controller: AVPictureInPictureController) -> Bool { paused }
    func pictureInPictureControllerTimeRangeForPlayback(_ controller: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: .zero, duration: .positiveInfinity)
    }
    func pictureInPictureController(_ controller: AVPictureInPictureController, didTransitionToRenderSize newRenderSize: CMVideoDimensions) {}
    func pictureInPictureController(_ controller: AVPictureInPictureController, skipByInterval skipInterval: CMTime, completion completionHandler: @escaping @Sendable () -> Void) {
        completionHandler()
    }
}

private struct BitcoinFrame: View {
    let rows: [Candle]
    let fetched: Date
    let failed: Bool

    var body: some View {
        if let first = rows.first, let last = rows.last {
            let change = last.close / first.open - 1
            let tint: Color = change >= 0 ? .mint : .pink
            let delayed = failed || fetched.timeIntervalSince(last.id) > 1080
            VStack(spacing: 6) {
                HStack {
                    Text("BTC / USD   24H").bold()
                    Spacer()
                    Text(delayed ? "Delayed" : "Coinbase").foregroundStyle(delayed ? Color.orange : .secondary)
                    Text(fetched, format: .dateTime.hour().minute())
                }
                .font(.system(size: 13))
                HStack {
                    Text(last.close, format: .currency(code: "USD").locale(Locale(identifier: "en_US")))
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    Spacer()
                    Text(change, format: .percent.precision(.fractionLength(2)).sign(strategy: .always()))
                        .bold().foregroundStyle(tint)
                }
                Chart(rows) { bar in
                    LineMark(x: .value("Time", bar.id), y: .value("Price", bar.close))
                        .foregroundStyle(tint)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis(.hidden)
                .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
            }
            .monospacedDigit().foregroundStyle(.white)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(width: 352, height: 198)
            .background(Color(red: 0.04, green: 0.06, blue: 0.10))
            .environment(\.colorScheme, .dark)
        }
    }
}
