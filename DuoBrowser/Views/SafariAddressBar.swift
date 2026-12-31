import SwiftUI

struct SafariAddressBar: View {
    @Bindable var tile: BrowserTileModel
    var compact: Bool = false
    @FocusState private var isEditing: Bool

    var body: some View {
        HStack(spacing: compact ? 6 : 10) {
            Button {
                tile.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: compact ? 15 : 16, weight: .semibold))
                    .frame(width: compact ? 28 : 32, height: compact ? 32 : 36)
            }
            .disabled(!tile.canGoBack)
            .foregroundStyle(tile.canGoBack ? .primary : .tertiary)

            Button {
                tile.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: compact ? 15 : 16, weight: .semibold))
                    .frame(width: compact ? 28 : 32, height: compact ? 32 : 36)
            }
            .disabled(!tile.canGoForward)
            .foregroundStyle(tile.canGoForward ? .primary : .tertiary)

            HStack(spacing: 6) {
                Image(systemName: tile.showingStartPage ? "magnifyingglass" : (tile.isSecure ? "lock.fill" : "globe"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tile.showingStartPage ? Color.secondary : (tile.isSecure ? Color.green : Color.secondary))

                TextField("Search or enter website", text: $tile.addressText)
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.webSearch)
                    .submitLabel(.go)
                    .focused($isEditing)
                    .onSubmit {
                        tile.navigate(to: tile.addressText)
                        isEditing = false
                    }

                if isEditing && !tile.addressText.isEmpty {
                    Button {
                        tile.addressText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Button {
                        tile.reloadOrStop()
                    } label: {
                        Image(systemName: tile.isLoading ? "xmark" : "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, compact ? 7 : 9)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isEditing ? Color.accentColor.opacity(0.6) : Color(.separator).opacity(0.35), lineWidth: 1)
            )

            if let shareURL = URL(string: tile.urlString), !tile.showingStartPage {
                ShareLink(item: shareURL) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: compact ? 15 : 16, weight: .medium))
                        .frame(width: compact ? 28 : 32, height: compact ? 32 : 36)
                }
                .foregroundStyle(.primary)
            } else {
                Button {
                    tile.goHome()
                } label: {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: compact ? 15 : 16, weight: .medium))
                        .frame(width: compact ? 28 : 32, height: compact ? 32 : 36)
                }
                .foregroundStyle(.secondary)
            }
        }
    }
}
