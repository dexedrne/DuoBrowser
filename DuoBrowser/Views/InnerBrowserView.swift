import SwiftUI

struct InnerBrowserView: View {
    @Bindable var appState: AppState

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

                if appState.screenLab.isOuterScreenEnabled {
                    Button {
                        appState.innerTab = .screenLab
                    } label: {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(appState.cameraKeepAlive.status.isActive ? .green : .orange)
                                .frame(width: 7, height: 7)
                            Text("Outer On")
                                .font(.caption2.weight(.semibold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(.secondarySystemFill), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.primary)
                }
            }
        }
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
