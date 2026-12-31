import SwiftUI

struct InnerBrowserView: View {
    @Bindable var appState: AppState

    @AppStorage("preventAutoLock") private var preventAutoLock = false

    @AppStorage("fixedCoverTurns") private var fixedTurns = -1
    @AppStorage("coverLandscapeTurns") private var landscapeTurns = 0
    @AppStorage("coverPortraitTurns") private var portraitTurns = 0

    @State private var editingWatchlist = false
    @State private var watchlistInput = ""
    @AppStorage("tradingViewWatchlist") private var savedWatchlist = ""

    var body: some View {
        VStack(spacing: 0) {
            browserToolbar
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)
                .background(.bar)

            Divider()

            GeometryReader { geo in
                tileCanvas(size: geo.size)
                    .padding(appState.tileCount > 1 && appState.maximizedTileID == nil ? 8 : 0)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: appState.tileCount)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: appState.maximizedTileID)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: appState.splitTwoVertically)
            }
            .background(Color(.systemGroupedBackground))
        }
        .alert("TradingView watchlist", isPresented: $editingWatchlist) {
            TextField("https://www.tradingview.com/watchlists/…", text: $watchlistInput)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            Button("Cancel", role: .cancel) {}
            Button("Show on Cover") {
                guard let url = ScreenLabConfig.watchlistURL(watchlistInput) else { return }
                savedWatchlist = url
                appState.screenLab.showWebsite(url)
            }
            .disabled(ScreenLabConfig.watchlistURL(watchlistInput) == nil)
        } message: {
            Text("Paste a shared list link from TradingView. Anyone with the link can view it. The cover uses a separate session. Never enter credentials there.")
        }
    }

    private var browserToolbar: some View {
        VStack(spacing: 8) {
            SafariAddressBar(tile: appState.activeTile)

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Text("Tiles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.trailing, 4)

                    ForEach(1...4, id: \.self) { count in
                        Button {
                            appState.setTileCount(count)
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: tileIcon(for: count))
                                    .font(.caption2.weight(.bold))
                                Text("\(count)")
                                    .font(.caption.weight(.bold))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                appState.tileCount == count
                                    ? Color.accentColor
                                    : Color(.secondarySystemFill),
                                in: Capsule()
                            )
                            .foregroundStyle(appState.tileCount == count ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if appState.tileCount == 2 && appState.maximizedTileID == nil {
                    Button {
                        appState.splitTwoVertically.toggle()
                    } label: {
                        Image(systemName: appState.splitTwoVertically ? "rectangle.split.2x1" : "rectangle.split.1x2")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemFill), in: Capsule())
                    }
                    .foregroundStyle(.primary)
                }

                Spacer()

                FloatingChartButton()
                coverMenu
            }
        }
    }

    private var coverStatus: String {
        let config = appState.screenLab
        guard config.isOuterScreenEnabled else { return "Outer Off" }
        guard config.keepAliveCameraRequested else { return "Paused" }
        switch appState.cameraKeepAlive.status {
        case .denied: return "Permission"
        case .unavailable: return "Unavailable"
        case .standby: return "Waiting"
        case .active: return config.isAccessoryAvailable ? "Outer On" : "Waiting"
        }
    }

    private var coverMenu: some View {
        let config = appState.screenLab
        return Menu {
            Button("Open ScreenLab", systemImage: "slider.horizontal.3") {
                appState.innerTab = .screenLab
            }
            if appState.cameraKeepAlive.status == .denied {
                Button("Camera Settings", systemImage: "gear") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            let landscape = appState.innerOrientation.isLandscape
            Toggle("Lock Cover Rotation", isOn: Binding(
                get: { fixedTurns >= 0 },
                set: { locked in
                    fixedTurns = locked ? automaticCoverTurns(
                        inner: appState.innerOrientation, landscape: landscapeTurns, portrait: portraitTurns
                    ) : -1
                }
            ))
            Picker(fixedTurns >= 0 ? "Locked Angle" : (landscape ? "Cover Rotation · Landscape" : "Cover Rotation · Portrait"),
                   selection: fixedTurns >= 0 ? $fixedTurns : (landscape ? $landscapeTurns : $portraitTurns)) {
                Text(fixedTurns >= 0 ? "Upright" : "Automatic").tag(0)
                Text("90° Left").tag(3)
                Text("90° Right").tag(1)
                Text("180°").tag(2)
            }
            .pickerStyle(.menu)
            Toggle("Outer Screen", isOn: Bindable(config).isOuterScreenEnabled)
            Toggle("Keep On While Unfolded", isOn: Bindable(config).keepAliveCameraRequested)
                .disabled(!config.isOuterScreenEnabled)
            Toggle("Prevent Auto-Lock", isOn: $preventAutoLock)
                .disabled(!config.isOuterScreenEnabled || !config.keepAliveCameraRequested)
            Menu("Price Chart", systemImage: "chart.xyaxis.line") {
                Button("Show Chart") {
                    config.mode = .chart
                    config.isOuterScreenEnabled = true
                }
                ChartControls()
            }
            Menu("TradingView", systemImage: "chart.xyaxis.line") {
                Button("Open Inside") {
                    appState.activeTile.navigate(to: "https://www.tradingview.com/")
                }
                if let url = ScreenLabConfig.watchlistURL(savedWatchlist) {
                    Button("Show Saved Watchlist") { config.showWebsite(url) }
                    Button("Forget Watchlist", role: .destructive) {
                        if config.widgetURLString == url {
                            config.mode = .clock
                            config.widgetURLString = ""
                        }
                        savedWatchlist = ""
                        watchlistInput = ""
                    }
                }
                Button("Set Cover Watchlist…") {
                    watchlistInput = savedWatchlist
                    editingWatchlist = true
                }
            }
            Button("Show Pump.fun", systemImage: "globe") {
                config.showPump()
            }
            Picker("Cover Design", selection: Bindable(config).mode) {
                ForEach(OuterDisplayMode.allCases) { mode in
                    Label(mode.label, systemImage: mode.symbol).tag(mode)
                }
            }
            .pickerStyle(.menu)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(config.isOuterScreenEnabled && config.keepAliveCameraRequested &&
                          appState.cameraKeepAlive.status.isActive && config.isAccessoryAvailable
                          ? Color.green : Color.orange)
                    .frame(width: 7, height: 7)
                Text(coverStatus).font(.caption2.weight(.semibold))
                Image(systemName: "chevron.down").font(.caption2)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color(.secondarySystemFill), in: Capsule())
            .foregroundStyle(.primary)
        }
        .accessibilityLabel("Outer screen, \(coverStatus)")
    }

    @ViewBuilder
    private func tileCanvas(size: CGSize) -> some View {
        let spacing: CGFloat = 8
        if let maxID = appState.maximizedTileID,
           let maximizedTile = appState.tiles.first(where: { $0.id == maxID }) {
            tileView(for: maximizedTile, isMulti: true, isMaximized: true)
        } else {
            switch appState.tileCount {
            case 1:
                tileView(for: appState.tiles[0], isMulti: false, isMaximized: false)
            case 2:
                if appState.splitTwoVertically {
                    HStack(spacing: spacing) {
                        tileView(for: appState.tiles[0], isMulti: true, isMaximized: false)
                        tileView(for: appState.tiles[1], isMulti: true, isMaximized: false)
                    }
                } else {
                    VStack(spacing: spacing) {
                        tileView(for: appState.tiles[0], isMulti: true, isMaximized: false)
                        tileView(for: appState.tiles[1], isMulti: true, isMaximized: false)
                    }
                }
            case 3:
                if size.width > size.height {
                    HStack(spacing: spacing) {
                        tileView(for: appState.tiles[0], isMulti: true, isMaximized: false)
                            .frame(width: (size.width - spacing) * 0.56)
                        VStack(spacing: spacing) {
                            tileView(for: appState.tiles[1], isMulti: true, isMaximized: false)
                            tileView(for: appState.tiles[2], isMulti: true, isMaximized: false)
                        }
                    }
                } else {
                    VStack(spacing: spacing) {
                        tileView(for: appState.tiles[0], isMulti: true, isMaximized: false)
                            .frame(height: (size.height - spacing) * 0.54)
                        HStack(spacing: spacing) {
                            tileView(for: appState.tiles[1], isMulti: true, isMaximized: false)
                            tileView(for: appState.tiles[2], isMulti: true, isMaximized: false)
                        }
                    }
                }
            default:
                VStack(spacing: spacing) {
                    HStack(spacing: spacing) {
                        tileView(for: appState.tiles[0], isMulti: true, isMaximized: false)
                        tileView(for: appState.tiles[1], isMulti: true, isMaximized: false)
                    }
                    HStack(spacing: spacing) {
                        tileView(for: appState.tiles[2], isMulti: true, isMaximized: false)
                        tileView(for: appState.tiles[3], isMulti: true, isMaximized: false)
                    }
                }
            }
        }
    }

    private func tileView(for tile: BrowserTileModel, isMulti: Bool, isMaximized: Bool) -> some View {
        BrowserTileView(
            tile: tile,
            isActive: appState.activeTileID == tile.id,
            isMultiTile: isMulti,
            isMaximized: isMaximized,
            onFocus: { appState.activeTileID = tile.id },
            onToggleMaximize: { appState.toggleMaximize(tileID: tile.id) }
        )
    }

    private func tileIcon(for count: Int) -> String {
        switch count {
        case 1: "square"
        case 2: "rectangle.split.1x2"
        case 3: "rectangle.3.group"
        default: "square.grid.2x2"
        }
    }
}
