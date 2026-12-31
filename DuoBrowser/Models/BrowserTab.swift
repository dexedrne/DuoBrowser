import Foundation
import Observation
import SwiftUI
import WebKit

struct FavoriteSite: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let urlString: String
    let symbol: String
    let tintHex: String

    var tint: Color { Color(hex: tintHex) }

    static let defaults: [FavoriteSite] = [
        FavoriteSite(title: "Apple", urlString: "https://www.apple.com", symbol: "apple.logo", tintHex: "#1C1C1E"),
        FavoriteSite(title: "Wikipedia", urlString: "https://www.wikipedia.org", symbol: "book.closed.fill", tintHex: "#2E6BE6"),
        FavoriteSite(title: "GitHub", urlString: "https://github.com", symbol: "chevron.left.forwardslash.chevron.right", tintHex: "#24292F"),
        FavoriteSite(title: "Hacker News", urlString: "https://news.ycombinator.com", symbol: "flame.fill", tintHex: "#FF6600"),
        FavoriteSite(title: "YouTube", urlString: "https://m.youtube.com", symbol: "play.rectangle.fill", tintHex: "#E62117"),
        FavoriteSite(title: "Reddit", urlString: "https://www.reddit.com", symbol: "bubble.left.and.bubble.right.fill", tintHex: "#FF4500"),
        FavoriteSite(title: "Weather", urlString: "https://www.weather.com", symbol: "cloud.sun.fill", tintHex: "#34AADC"),
        FavoriteSite(title: "Maps", urlString: "https://maps.apple.com", symbol: "map.fill", tintHex: "#34C759")
    ]
}

@MainActor
@Observable
final class BrowserTileModel: Identifiable {
    let id: Int
    var title: String = "Start Page"
    var urlString: String = ""
    var addressText: String = ""
    var isLoading: Bool = false
    var estimatedProgress: Double = 0.0
    var canGoBack: Bool = false
    var canGoForward: Bool = false
    var isSecure: Bool = false
    var showingStartPage: Bool = true
    var errorMessage: String?

    @ObservationIgnored
    weak var webView: WKWebView?

    init(id: Int, initialURL: String? = nil) {
        self.id = id
        if let initialURL, !initialURL.isEmpty {
            self.urlString = initialURL
            self.addressText = initialURL
            self.showingStartPage = false
        }
    }

    var displayHost: String {
        if showingStartPage || urlString.isEmpty {
            return "Favorites"
        }
        guard let url = URL(string: urlString), let host = url.host() else {
            return urlString
        }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    func navigate(to rawInput: String) {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetURLString: String
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            targetURLString = trimmed
        } else if trimmed.contains(".") && !trimmed.contains(" ") {
            targetURLString = "https://\(trimmed)"
        } else {
            let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trimmed
            targetURLString = "https://www.google.com/search?q=\(encoded)"
        }

        guard let url = URL(string: targetURLString) else {
            errorMessage = "Invalid address"
            return
        }

        errorMessage = nil
        isSecure = false
        urlString = targetURLString
        addressText = targetURLString
        showingStartPage = false
        webView?.load(URLRequest(url: url))
    }

    func goHome() {
        webView?.stopLoading()
        showingStartPage = true
        urlString = ""
        addressText = ""
        title = "Start Page"
        isLoading = false
        estimatedProgress = 0
        isSecure = false
        errorMessage = nil
    }

    func goBack() {
        webView?.goBack()
    }

    func goForward() {
        webView?.goForward()
    }

    func reloadOrStop() {
        if isLoading {
            webView?.stopLoading()
        } else if !showingStartPage, let url = URL(string: urlString) {
            if webView?.url != nil {
                webView?.reload()
            } else {
                webView?.load(URLRequest(url: url))
            }
        }
    }

    func syncState(from webView: WKWebView) {
        if let currentURL = webView.url?.absoluteString, currentURL != "about:blank" {
            urlString = currentURL
            addressText = currentURL
            isSecure = webView.hasOnlySecureContent && webView.url?.scheme == "https" && !webView.isLoading
            showingStartPage = false
        }
        if let pageTitle = webView.title, !pageTitle.isEmpty {
            title = pageTitle
        }
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
        isLoading = webView.isLoading
        estimatedProgress = webView.estimatedProgress
    }
}
