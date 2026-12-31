import SwiftUI

struct ClosedOuterView: View {
    @Bindable var appState: AppState

    private var showingScreenLab: Bool {
        appState.screenLab.isOuterScreenEnabled
            && appState.screenLab.showOuterScreenWhenClosed
            && !appState.closedShowsBrowserOverride
    }

    var body: some View {
        ZStack {
            if showingScreenLab {
                OuterScreenCanvas(config: appState.screenLab, isInteractive: true)
                    .ignoresSafeArea()

                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                appState.closedShowsBrowserOverride = true
                            }
                        } label: {
                            Label("Browser", systemImage: "safari")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(.ultraThinMaterial, in: Capsule())
                                .foregroundStyle(appState.screenLab.effectiveTextColor)
                        }
                        .padding(18)
                    }
                }
            } else {
                VStack(spacing: 0) {
                    BrowserTileView(
                        tile: appState.activeTile,
                        isActive: true,
                        isMultiTile: false,
                        isMaximized: false,
                        onFocus: {},
                        onToggleMaximize: {}
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider()

                    HStack(spacing: 8) {
                        SafariAddressBar(tile: appState.activeTile, compact: true)

                        if appState.screenLab.isOuterScreenEnabled {
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    appState.closedShowsBrowserOverride = false
                                }
                            } label: {
                                Image(systemName: "sparkles.rectangle.stack")
                                    .font(.system(size: 16, weight: .semibold))
                                    .frame(width: 34, height: 34)
                                    .background(Color(.secondarySystemFill), in: Circle())
                            }
                            .foregroundStyle(Color.accentColor)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.bar)
                }
                .background(Color(.systemBackground).ignoresSafeArea())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
