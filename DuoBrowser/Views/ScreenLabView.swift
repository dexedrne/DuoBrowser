import DuoCoverKit
import PhotosUI
import SwiftUI

struct ScreenLabView: View {
    @Bindable var appState: AppState
    @AppStorage("preventAutoLock") private var preventAutoLock = false
    @AppStorage("coverTimerEnd") private var timerEnd = 0.0
    @State private var selectedPhotoItem: PhotosPickerItem?

    private var config: ScreenLabConfig { appState.screenLab }

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > 560
            ScrollView {
                if isWide {
                    HStack(alignment: .top, spacing: 20) {
                        previewColumn
                            .frame(width: min(260, geo.size.width * 0.40))
                        controlsColumn
                            .frame(maxWidth: .infinity)
                    }
                    .padding(20)
                } else {
                    VStack(spacing: 20) {
                        previewColumn
                        controlsColumn
                    }
                    .padding(16)
                }
            }
            .background(Color(.systemGroupedBackground))
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    config.savePhoto(data)
                }
            }
        }
    }

    private var previewColumn: some View {
        VStack(spacing: 14) {
            VStack(spacing: 8) {
                HStack {
                    Label("Outer Screen", systemImage: "iphone.rear.camera")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("466×678 pt")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                // Exact iPhone Duo outer display aspect ratio (1398 x 2034 / 466 x 678)
                OuterScreenCanvas(config: config, isInteractive: false, isPreview: true)
                    .aspectRatio(466.0 / 678.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.18), lineWidth: 5)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
            }

            // Live status card
            VStack(alignment: .leading, spacing: 8) {
                statusRow(
                    title: "Outer Screen",
                    value: config.isOuterScreenEnabled ? "Enabled" : "Disabled",
                    color: config.isOuterScreenEnabled ? .green : .secondary
                )
                statusRow(
                    title: "iOS Accessory",
                    value: appState.cameraKeepAlive.isAccessoryAvailable ? "Ready" : "Waiting",
                    color: appState.cameraKeepAlive.isAccessoryAvailable ? .green : .orange
                )
                statusRow(
                    title: "Camera Bridge",
                    value: appState.cameraKeepAlive.status.label,
                    color: appState.cameraKeepAlive.status.isActive ? .green : .secondary
                )
                if let enabled = appState.cameraKeepAlive.multitaskingEnabled {
                    statusRow(
                        title: "Camera multitasking",
                        value: enabled ? "Enabled" : "Unavailable",
                        color: enabled ? .green : .secondary
                    )
                    Text("The cover requires DuoBrowser to stay visible. Going Home stops the camera.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func statusRow(title: String, value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            HStack(spacing: 5) {
                Circle()
                    .fill(color)
                    .frame(width: 7, height: 7)
                Text(value)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        }
    }

    private var controlsColumn: some View {
        VStack(spacing: 16) {
            powerControlCard
            viewfinderControlCard
            modePickerCard
            modeCustomizationCard
            styleCard
            systemInfoCard
        }
    }

    private var viewfinderControlCard: some View {
        let sizeBinding = Bindable(config).viewfinderSize
        let currentSize = Int(config.viewfinderSize.rounded())

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Inner Viewfinder Size", systemImage: "viewfinder")
                    .font(.headline)
                Spacer()
                Text(currentSize <= 2 ? "Minimal (\(currentSize) pt)" : "\(currentSize) pt")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Text("iOS requires an active camera viewfinder on the inner screen to keep `CameraCaptureAccessory` lit on the outer screen. Shrink it down to 1 pt to make it nearly invisible, or drag it anywhere.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Slider(value: sizeBinding, in: 1...180, step: 1)

            HStack(spacing: 8) {
                ForEach([1, 24, 64, 120], id: \.self) { preset in
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            config.viewfinderSize = Double(preset)
                        }
                    } label: {
                        Text(preset == 1 ? "Min (1 pt)" : "\(preset) pt")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                currentSize == preset
                                    ? Color.accentColor
                                    : Color(.tertiarySystemGroupedBackground),
                                in: Capsule()
                            )
                            .foregroundStyle(currentSize == preset ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Viewfinder Opacity: \(Int((config.viewfinderOpacity * 100).rounded()))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: Bindable(config).viewfinderOpacity, in: 0.02...1.0)
            }

            Toggle("Show Subtle Border", isOn: Bindable(config).viewfinderShowBorder)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var powerControlCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Outer Display Control")
                .font(.headline)

            Toggle(isOn: Bindable(config).isOuterScreenEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Enable Outer Screen")
                        .font(.subheadline.weight(.semibold))
                    Text("Show your custom ScreenLab display on the cover screen")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Toggle(isOn: Bindable(config).keepAliveCameraRequested) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Keep On While Unfolded")
                        .font(.subheadline.weight(.semibold))
                    Text("Runs the optional CameraCaptureAccessory bridge so iOS keeps the outer screen illuminated when unfolded.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(!config.isOuterScreenEnabled)

            Divider()

            Toggle(isOn: $preventAutoLock) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Prevent Auto-Lock")
                        .font(.subheadline.weight(.semibold))
                    Text("Keeps your phone unlocked while the outer display and camera are active. Uses more battery.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .disabled(!config.isOuterScreenEnabled || !config.keepAliveCameraRequested)

            Divider()

            Toggle(isOn: Bindable(config).showOuterScreenWhenClosed) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Show ScreenLab When Closed")
                        .font(.subheadline.weight(.semibold))
                    Text("When off, closing the Duo opens compact full-bleed Safari")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var modePickerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Display Mode")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 10)], spacing: 10) {
                ForEach(OuterDisplayMode.allCases) { mode in
                    Button {
                        config.mode = mode
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: mode.symbol)
                                .font(.system(size: 18, weight: .semibold))
                            Text(mode.label)
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            config.mode == mode
                                ? Color.accentColor
                                : Color(.tertiarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .foregroundStyle(config.mode == mode ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    @ViewBuilder
    private var modeCustomizationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Customize \(config.mode.label)")
                .font(.headline)

            switch config.mode {
            case .chart:
                ChartControls()
                Text("Coinbase USD candles refresh every minute. Cycle shows each coin for 30 seconds. Prices may be delayed.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .markets:
                Text("BTC, ETH and SOL spot prices in USD from Coinbase. Refreshes every minute while visible. Prices may be delayed.")
            case .world:
                Text("Local times in New York, London, Tokyo and Sydney. The weekday follows each city.")
            case .countdown:
                Text("Start a visual countdown. No sound or notifications.")
                HStack {
                    ForEach([5, 15, 25, 60], id: \.self) { minutes in
                        Button("\(minutes)m") {
                            timerEnd = Date.now.timeIntervalSince1970 + Double(minutes * 60)
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                Button("Reset", role: .destructive) { timerEnd = 0 }
            case .clock:
                TextField("Greeting / status line", text: Bindable(config).clockGreeting)
                    .textFieldStyle(.roundedBorder)
                Toggle("Show Date", isOn: Bindable(config).showDate)
                Toggle("Show Seconds", isOn: Bindable(config).showSeconds)

            case .banner:
                TextField("Headline", text: Bindable(config).headline)
                    .textFieldStyle(.roundedBorder)
                TextField("Subtitle", text: Bindable(config).subtitle)
                    .textFieldStyle(.roundedBorder)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Text Size: \(Int(config.bannerFontScale * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: Bindable(config).bannerFontScale, in: 0.5...1.6)
                }

            case .ambient:
                TextField("Optional caption", text: Bindable(config).headline)
                    .textFieldStyle(.roundedBorder)
                Toggle("Breathing Animation", isOn: Bindable(config).animateAmbient)

            case .photo:
                let hasPhoto = config.customPhoto != nil
                HStack(spacing: 12) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(hasPhoto ? "Change Photo" : "Choose Photo", systemImage: "photo.on.rectangle")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    if hasPhoto {
                        Button("Remove", role: .destructive) {
                            config.clearPhoto()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                TextField("Optional overlay text", text: Bindable(config).photoOverlayText)
                    .textFieldStyle(.roundedBorder)
                Toggle("Fill Full Outer Screen", isOn: Bindable(config).photoFillMode)

            case .webWidget:
                TextField("https://...", text: Bindable(config).widgetURLString)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                Text("The cover uses a separate temporary session. Only enter public HTTPS links. Anyone facing the cover can see this page.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

            case .counter:
                TextField("Label", text: Bindable(config).counterTitle)
                    .textFieldStyle(.roundedBorder)
                HStack {
                    Text("Value: \(config.counterValue)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    Spacer()
                    Button("−") {
                        config.counterValue = max(0, config.counterValue - 1)
                    }
                    .buttonStyle(.bordered)
                    Button("+") {
                        config.incrementCounter()
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Reset") {
                        config.resetCounter()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var styleCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Theme & Appearance")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(AmbientPreset.allCases) { preset in
                        Button {
                            config.ambientPreset = preset
                        } label: {
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: preset.colors.map { Color(hex: $0) },
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 56, height: 38)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(
                                                config.ambientPreset == preset ? Color.accentColor : .clear,
                                                lineWidth: 2.5
                                            )
                                    )
                                Text(preset.label)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if config.ambientPreset == .custom {
                ColorPicker("Primary Color", selection: Bindable(config).primaryColor, supportsOpacity: false)
                ColorPicker("Secondary Color", selection: Bindable(config).secondaryColor, supportsOpacity: false)
            }

            ColorPicker("Text Color", selection: Bindable(config).textColor, supportsOpacity: false)

            Toggle("Show ScreenLab Badge", isOn: Bindable(config).showCornerBadge)

            VStack(alignment: .leading, spacing: 4) {
                Text("Screen Dimmer: \(Int(config.dimmerOpacity * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: Bindable(config).dimmerOpacity, in: 0...0.85)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var systemInfoCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Color.accentColor)
                .font(.subheadline)
                .padding(.top, 2)
            Text("On iPhone Duo running iOS 27.1+, Apple limits simultaneous outer-screen power while unfolded to apps using `CameraCaptureAccessory` with an active camera session. When folded closed, your ScreenLab design always fills the 5.4″ outer display with zero black bars.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
