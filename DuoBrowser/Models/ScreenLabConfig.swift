import Foundation
import Observation
import SwiftUI
import UIKit

enum OuterDisplayMode: String, CaseIterable, Identifiable, Codable {
    case clock, chart, markets, world, countdown
    case banner
    case ambient
    case photo
    case webWidget
    case counter

    var id: String { rawValue }

    var label: String {
        switch self {
        case .chart: "Chart"
        case .markets: "Crypto"
        case .world: "World"
        case .countdown: "Timer"
        case .clock: "Clock"
        case .banner: "Banner"
        case .ambient: "Ambient"
        case .photo: "Photo"
        case .webWidget: "Web"
        case .counter: "Focus"
        }
    }

    var symbol: String {
        switch self {
        case .clock: "clock.fill"
        case .banner: "textformat.size"
        case .ambient: "sparkles"
        case .photo: "photo.fill"
        case .webWidget: "globe"
        case .counter: "plus.circle"
        case .chart: "chart.xyaxis.line"
        case .markets: "chart.line.uptrend.xyaxis"
        case .world: "globe.europe.africa"
        case .countdown: "timer"
        }
    }
}

enum AmbientPreset: String, CaseIterable, Identifiable, Codable {
    case midnightAurora
    case solarFlare
    case oceanGlass
    case neonPulse
    case paperMinimal
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .midnightAurora: "Aurora"
        case .solarFlare: "Solar"
        case .oceanGlass: "Ocean"
        case .neonPulse: "Neon"
        case .paperMinimal: "Paper"
        case .custom: "Custom"
        }
    }

    var colors: [String] {
        switch self {
        case .midnightAurora: ["#0D1B2A", "#1B4332", "#48CAE4"]
        case .solarFlare: ["#1E130C", "#B83B0F", "#FF9F1C"]
        case .oceanGlass: ["#03045E", "#0077B6", "#90E0EF"]
        case .neonPulse: ["#12002B", "#7B2CBF", "#FF006E"]
        case .paperMinimal: ["#F6F4EE", "#E8E2D5", "#D4CCBB"]
        case .custom: ["#0A84FF", "#5E5CE6", "#BF5AF2"]
        }
    }

    var isLight: Bool {
        self == .paperMinimal
    }
}

@MainActor
@Observable
final class ScreenLabConfig {
    private static let storageKey = "com.duobrowser.screenlab.v1"
    private static let photoFileName = "screenlab_custom_photo.jpg"

    var isOuterScreenEnabled: Bool = true { didSet { save() } }
    var showOuterScreenWhenClosed: Bool = true { didSet { save() } }
    var keepAliveCameraRequested: Bool = true { didSet { save() } }
    var viewfinderSize: Double = 44.0 { didSet { save() } }
    var viewfinderOpacity: Double = 0.85 { didSet { save() } }
    var viewfinderShowBorder: Bool = true { didSet { save() } }

    var mode: OuterDisplayMode = .clock { didSet { save() } }
    var ambientPreset: AmbientPreset = .midnightAurora { didSet { save() } }
    var animateAmbient: Bool = true { didSet { save() } }

    var customPrimaryHex: String = "#0A84FF" { didSet { save() } }
    var customSecondaryHex: String = "#5E5CE6" { didSet { save() } }
    var textColorHex: String = "#FFFFFF" { didSet { save() } }

    var headline: String = "DUO STUDIO" { didSet { save() } }
    var subtitle: String = "Custom Outer Display" { didSet { save() } }
    var clockGreeting: String = "Stay focused." { didSet { save() } }
    var showSeconds: Bool = false { didSet { save() } }
    var showDate: Bool = true { didSet { save() } }
    var showCornerBadge: Bool = true { didSet { save() } }
    var bannerFontScale: Double = 1.0 { didSet { save() } }
    var dimmerOpacity: Double = 0.0 { didSet { save() } }

    var photoFillMode: Bool = true { didSet { save() } }
    var photoOverlayText: String = "" { didSet { save() } }

    var widgetURLString: String = "https://www.apple.com" { didSet { save() } }

    var counterTitle: String = "TAPS" { didSet { save() } }
    var counterValue: Int = 0 { didSet { save() } }

    // Runtime-only status
    var isAccessoryAvailable: Bool = false
    var customPhoto: UIImage?

    private struct PersistedState: Codable {
        var isOuterScreenEnabled: Bool
        var showOuterScreenWhenClosed: Bool
        var keepAliveCameraRequested: Bool
        var viewfinderSize: Double?
        var viewfinderOpacity: Double?
        var viewfinderShowBorder: Bool?
        var mode: OuterDisplayMode
        var ambientPreset: AmbientPreset
        var animateAmbient: Bool
        var customPrimaryHex: String
        var customSecondaryHex: String
        var textColorHex: String
        var headline: String
        var subtitle: String
        var clockGreeting: String
        var showSeconds: Bool
        var showDate: Bool
        var showCornerBadge: Bool
        var bannerFontScale: Double
        var dimmerOpacity: Double
        var photoFillMode: Bool
        var photoOverlayText: String
        var widgetURLString: String
        var counterTitle: String
        var counterValue: Int
    }

    init() {
        load()
        loadPhotoFromDisk()
        if ProcessInfo.processInfo.arguments.contains("--btc-chart") {
            mode = .chart
        } else if ProcessInfo.processInfo.arguments.contains("--pump-cover") {
            showPump()
        }
    }

    static func watchlistURL(_ input: String) -> String? {
        guard let url = URLComponents(string: input.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.lowercased() == "https",
              ["www.tradingview.com", "tradingview.com"].contains(url.host?.lowercased()),
              url.user == nil, url.password == nil, url.port == nil,
              url.percentEncodedPath.wholeMatch(of: #/\/watchlists\/[0-9]+\/?/#) != nil
        else { return nil }
        return "https://www.tradingview.com" + url.percentEncodedPath
    }

    func showPump() {
        showWebsite("https://pump.fun/")
    }

    func showWebsite(_ address: String) {
        widgetURLString = address
        mode = .webWidget
        isOuterScreenEnabled = true
    }

    var primaryColor: Color {
        get { Color(hex: customPrimaryHex) }
        set { customPrimaryHex = newValue.toHex() ?? customPrimaryHex }
    }

    var secondaryColor: Color {
        get { Color(hex: customSecondaryHex) }
        set { customSecondaryHex = newValue.toHex() ?? customSecondaryHex }
    }

    var textColor: Color {
        get { Color(hex: textColorHex) }
        set { textColorHex = newValue.toHex() ?? textColorHex }
    }

    var activeGradientColors: [Color] {
        if ambientPreset == .custom {
            return [primaryColor, secondaryColor, primaryColor.opacity(0.8)]
        }
        return ambientPreset.colors.map { Color(hex: $0) }
    }

    var effectiveTextColor: Color {
        if ambientPreset == .paperMinimal && textColorHex.uppercased() == "#FFFFFF" {
            return Color(hex: "#1C1C1E")
        }
        return textColor
    }

    func savePhoto(_ data: Data) {
        guard let image = UIImage(data: data) else { return }
        customPhoto = image
        if let url = photoFileURL(), let jpeg = image.jpegData(compressionQuality: 0.88) {
            try? jpeg.write(to: url, options: .atomic)
        }
    }

    func clearPhoto() {
        customPhoto = nil
        if let url = photoFileURL() {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func incrementCounter() {
        counterValue += 1
    }

    func resetCounter() {
        counterValue = 0
    }

    private func photoFileURL() -> URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent(Self.photoFileName)
    }

    private func loadPhotoFromDisk() {
        guard let url = photoFileURL(), let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else { return }
        customPhoto = image
    }

    private func save() {
        let state = PersistedState(
            isOuterScreenEnabled: isOuterScreenEnabled,
            showOuterScreenWhenClosed: showOuterScreenWhenClosed,
            keepAliveCameraRequested: keepAliveCameraRequested,
            viewfinderSize: viewfinderSize,
            viewfinderOpacity: viewfinderOpacity,
            viewfinderShowBorder: viewfinderShowBorder,
            mode: mode,
            ambientPreset: ambientPreset,
            animateAmbient: animateAmbient,
            customPrimaryHex: customPrimaryHex,
            customSecondaryHex: customSecondaryHex,
            textColorHex: textColorHex,
            headline: headline,
            subtitle: subtitle,
            clockGreeting: clockGreeting,
            showSeconds: showSeconds,
            showDate: showDate,
            showCornerBadge: showCornerBadge,
            bannerFontScale: bannerFontScale,
            dimmerOpacity: dimmerOpacity,
            photoFillMode: photoFillMode,
            photoOverlayText: photoOverlayText,
            widgetURLString: widgetURLString,
            counterTitle: counterTitle,
            counterValue: counterValue
        )
        if let encoded = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(encoded, forKey: Self.storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else { return }
        isOuterScreenEnabled = state.isOuterScreenEnabled
        showOuterScreenWhenClosed = state.showOuterScreenWhenClosed
        keepAliveCameraRequested = state.keepAliveCameraRequested
        if let vSize = state.viewfinderSize { viewfinderSize = vSize }
        if let vOpacity = state.viewfinderOpacity { viewfinderOpacity = vOpacity }
        if let vBorder = state.viewfinderShowBorder { viewfinderShowBorder = vBorder }
        mode = state.mode
        ambientPreset = state.ambientPreset
        animateAmbient = state.animateAmbient
        customPrimaryHex = state.customPrimaryHex
        customSecondaryHex = state.customSecondaryHex
        textColorHex = state.textColorHex
        headline = state.headline
        subtitle = state.subtitle
        clockGreeting = state.clockGreeting
        showSeconds = state.showSeconds
        showDate = state.showDate
        showCornerBadge = state.showCornerBadge
        bannerFontScale = state.bannerFontScale
        dimmerOpacity = state.dimmerOpacity
        photoFillMode = state.photoFillMode
        photoOverlayText = state.photoOverlayText
        widgetURLString = state.widgetURLString
        counterTitle = state.counterTitle
        counterValue = state.counterValue
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 10, 132, 255)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    func toHex() -> String? {
        let uiColor = UIColor(self)
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        guard uiColor.getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }
}
