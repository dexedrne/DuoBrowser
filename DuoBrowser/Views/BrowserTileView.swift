import SwiftUI

struct BrowserTileView: View {
    @Bindable var tile: BrowserTileModel
    let isActive: Bool
    let isMultiTile: Bool
    let isMaximized: Bool
    let onFocus: () -> Void
    let onToggleMaximize: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if isMultiTile || isMaximized {
                tileHeader
            }

            if tile.isLoading && tile.estimatedProgress > 0 && tile.estimatedProgress < 1.0 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.accentColor)
                        .frame(width: geo.size.width * tile.estimatedProgress, height: 2.5)
                        .animation(.linear(duration: 0.15), value: tile.estimatedProgress)
                }
                .frame(height: 2.5)
            }

            ZStack {
                WebViewContainer(tile: tile)
                    .opacity(tile.showingStartPage ? 0 : 1)

                if tile.showingStartPage {
                    StartPageView(tile: tile, compact: isMultiTile && !isMaximized)
                }

                if let error = tile.errorMessage, !tile.showingStartPage {
                    errorBanner(error)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: isMultiTile ? 16 : 0, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isMultiTile ? 16 : 0, style: .continuous)
                .strokeBorder(
                    isMultiTile ? (isActive ? Color.accentColor.opacity(0.9) : Color(.separator).opacity(0.5)) : .clear,
                    lineWidth: isActive ? 2 : 0.75
                )
        )
        .shadow(
            color: isMultiTile ? .black.opacity(isActive ? 0.12 : 0.05) : .clear,
            radius: isActive ? 8 : 4,
            y: 2
        )
        .simultaneousGesture(
            TapGesture().onEnded { onFocus() }
        )
    }

    private var tileHeader: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(isActive ? Color.accentColor : Color(.tertiaryLabel))
                .frame(width: 7, height: 7)

            Image(systemName: tile.isSecure ? "lock.fill" : "globe")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tile.isSecure ? .green : .secondary)

            Text(tile.displayHost)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(.primary)

            Spacer(minLength: 4)

            Button {
                onFocus()
                tile.goHome()
            } label: {
                Image(systemName: "house")
                    .font(.caption.weight(.medium))
                    .frame(width: 24, height: 24)
            }
            .foregroundStyle(.secondary)

            Button {
                onFocus()
                tile.reloadOrStop()
            } label: {
                Image(systemName: tile.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.caption.weight(.medium))
                    .frame(width: 24, height: 24)
            }
            .foregroundStyle(.secondary)

            Button {
                onToggleMaximize()
            } label: {
                Image(systemName: isMaximized ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.caption.weight(.semibold))
                    .frame(width: 24, height: 24)
            }
            .foregroundStyle(isMaximized ? Color.accentColor : .secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(isActive ? Color.accentColor.opacity(0.08) : Color(.secondarySystemBackground))
        .contentShape(Rectangle())
        .onTapGesture { onFocus() }
    }

    private func errorBanner(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("Couldn't Load Page")
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Button("Try Again") {
                tile.reloadOrStop()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).opacity(0.96))
    }
}

struct StartPageView: View {
    @Bindable var tile: BrowserTileModel
    let compact: Bool

    private let columns = [
        GridItem(.adaptive(minimum: 74, maximum: 110), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: compact ? 16 : 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Favorites")
                        .font(compact ? .headline : .title2.bold())
                    Text("Tap a site or enter an address above")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(FavoriteSite.defaults) { site in
                        Button {
                            tile.navigate(to: site.urlString)
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(site.tint.gradient)
                                        .frame(width: compact ? 52 : 62, height: compact ? 52 : 62)
                                        .shadow(color: site.tint.opacity(0.28), radius: 6, y: 3)

                                    Image(systemName: site.symbol)
                                        .font(.system(size: compact ? 20 : 24, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                                Text(site.title)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(compact ? 16 : 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            LinearGradient(
                colors: [Color(.systemGroupedBackground), Color(.secondarySystemGroupedBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
    }
}
