import SwiftUI
import WebKit

struct WebViewContainer: UIViewRepresentable {
    let tile: BrowserTileModel

    func makeCoordinator() -> Coordinator {
        Coordinator(tile: tile)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.preferredHTTPSNavigationPolicy = .errorOnFailure
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground
        webView.scrollView.backgroundColor = .systemBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic

        context.coordinator.observe(webView)
        tile.webView = webView

        if !tile.showingStartPage, let url = URL(string: tile.urlString) {
            webView.load(URLRequest(url: url))
        }

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if tile.webView !== webView {
            tile.webView = webView
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        coordinator.invalidateObservers()
        webView.stopLoading()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        private let tile: BrowserTileModel
        private var observations: [NSKeyValueObservation] = []

        init(tile: BrowserTileModel) {
            self.tile = tile
        }

        func observe(_ webView: WKWebView) {
            observations = [
                webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.tile.estimatedProgress = view.estimatedProgress
                    }
                },
                webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.tile.isLoading = view.isLoading
                    }
                },
                webView.observe(\.title, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        if let title = view.title, !title.isEmpty {
                            self?.tile.title = title
                        }
                    }
                },
                webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.tile.canGoBack = view.canGoBack
                    }
                },
                webView.observe(\.canGoForward, options: [.new]) { [weak self] view, _ in
                    Task { @MainActor in
                        self?.tile.canGoForward = view.canGoForward
                    }
                }
            ]
        }

        func invalidateObservers() {
            observations.removeAll()
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            tile.errorMessage = nil
            tile.syncState(from: webView)
        }

        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            tile.syncState(from: webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            tile.syncState(from: webView)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            tile.errorMessage = error.localizedDescription
            tile.isLoading = false
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            let nsError = error as NSError
            if nsError.code == NSURLErrorCancelled { return }
            tile.errorMessage = error.localizedDescription
            tile.isLoading = false
        }
    }
}

struct SimpleWebView: UIViewRepresentable {
    let urlString: String

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.preferredHTTPSNavigationPolicy = .errorOnFailure
        // A public cover must never inherit the browser's signed-in sessions.
        config.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .clear
        loadIfNeeded(in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // The parent changes view identity only when the configured URL changes.
    }

    private func normalizeURL(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        return "https://\(trimmed)"
    }

    private func loadIfNeeded(in webView: WKWebView) {
        guard let url = URL(string: normalizeURL(urlString)) else { return }
        webView.load(URLRequest(url: url))
    }
}
