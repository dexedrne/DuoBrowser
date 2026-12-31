import SwiftUI

struct OuterScreenCanvas: View {
    @Bindable var config: ScreenLabConfig
    var isInteractive: Bool = true
    var isPreview: Bool = false

    @AppStorage("coverTimerEnd") private var timerEnd = 0.0
    @State private var ambientPhase = false

    var body: some View {
        ZStack {
            if config.isOuterScreenEnabled {
                if config.mode == .chart {
                    Color(red: 0.04, green: 0.06, blue: 0.10).ignoresSafeArea()
                } else {
                    backgroundLayer
                }

                contentLayer
                    .padding(isPreview ? 18 : 28)

                if config.showCornerBadge && ![.webWidget, .chart, .markets, .world].contains(config.mode) {
                    VStack {
                        HStack {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: isPreview ? 5 : 7, height: isPreview ? 5 : 7)
                                Text("SCREENLAB")
                                    .font(.system(size: isPreview ? 8 : 10, weight: .bold, design: .rounded))
                                    .tracking(1.2)
                            }
                            .padding(.horizontal, isPreview ? 7 : 10)
                            .padding(.vertical, isPreview ? 3 : 5)
                            .background(.ultraThinMaterial, in: Capsule())
                            .foregroundStyle(config.effectiveTextColor)
                            Spacer()
                        }
                        Spacer()
                    }
                    .padding(isPreview ? 12 : 20)
                }

                if config.dimmerOpacity > 0.01 {
                    Color.black
                        .opacity(config.dimmerOpacity)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
            } else {
                Color.black
                    .ignoresSafeArea()
                VStack(spacing: 10) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: isPreview ? 24 : 40))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("Outer Screen Disabled")
                        .font(isPreview ? .caption.weight(.semibold) : .headline)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .onAppear {
            if config.animateAmbient {
                withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                    ambientPhase = true
                }
            }
        }
        .onChange(of: config.animateAmbient) { _, animate in
            if animate {
                withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                    ambientPhase = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.4)) {
                    ambientPhase = false
                }
            }
        }
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        let colors = config.activeGradientColors
        ZStack {
            LinearGradient(
                colors: colors,
                startPoint: ambientPhase ? .topTrailing : .topLeading,
                endPoint: ambientPhase ? .bottomLeading : .bottomTrailing
            )
            .ignoresSafeArea()

            if config.mode == .ambient || config.mode == .clock {
                Circle()
                    .fill(colors.last?.opacity(0.55) ?? .cyan.opacity(0.4))
                    .blur(radius: isPreview ? 40 : 90)
                    .scaleEffect(ambientPhase ? 1.25 : 0.9)
                    .offset(
                        x: ambientPhase ? (isPreview ? 25 : 70) : (isPreview ? -25 : -70),
                        y: ambientPhase ? (isPreview ? -30 : -80) : (isPreview ? 30 : 80)
                    )
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private var contentLayer: some View {
        switch config.mode {
        case .chart:
            PriceChart(compact: isPreview)
        case .markets:
            GeometryReader { bounds in
                let wide = bounds.size.width > bounds.size.height
                CryptoBoard(compact: isPreview || wide)
                    .padding(.horizontal, wide ? 56 : 0)
                    .frame(maxHeight: .infinity)
                    .foregroundStyle(config.effectiveTextColor)
            }
        case .world:
            worldClock
                .padding(.horizontal, isPreview ? 0 : 20)
        case .countdown:
            countdown
        case .clock:
            clockContent
        case .banner:
            bannerContent
        case .ambient:
            ambientContent
        case .photo:
            photoContent
        case .webWidget:
            webWidgetContent
        case .counter:
            counterContent
        }
    }

    private var clockContent: some View {
        TimelineView(.periodic(from: Calendar.current.dateInterval(of: .minute, for: .now)?.start ?? .now, by: config.showSeconds ? 1 : 60)) { context in
            VStack(spacing: isPreview ? 6 : 12) {
                if config.showDate {
                    Text(context.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                        .font(.system(size: isPreview ? 11 : 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(config.effectiveTextColor.opacity(0.8))
                        .textCase(.uppercase)
                        .tracking(1.1)
                }

                Text(
                    config.showSeconds
                        ? context.date.formatted(.dateTime.hour().minute().second())
                        : context.date.formatted(.dateTime.hour().minute())
                )
                .font(.system(size: isPreview ? 42 : 84, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(config.effectiveTextColor)

                if !config.clockGreeting.isEmpty {
                    Text(config.clockGreeting)
                        .font(.system(size: isPreview ? 11 : 19, weight: .medium, design: .rounded))
                        .foregroundStyle(config.effectiveTextColor.opacity(0.82))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var bannerContent: some View {
        VStack(spacing: isPreview ? 8 : 14) {
            Text(config.headline.isEmpty ? "DUO" : config.headline)
                .font(.system(size: (isPreview ? 28 : 58) * config.bannerFontScale, weight: .black, design: .rounded))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.35)
                .foregroundStyle(config.effectiveTextColor)

            if !config.subtitle.isEmpty {
                Text(config.subtitle)
                    .font(.system(size: isPreview ? 12 : 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(config.effectiveTextColor.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var ambientContent: some View {
        VStack(spacing: isPreview ? 8 : 16) {
            Image(systemName: "sparkles")
                .font(.system(size: isPreview ? 28 : 56, weight: .light))
                .foregroundStyle(config.effectiveTextColor.opacity(0.9))
                .symbolEffect(.pulse, value: ambientPhase)

            if !config.headline.isEmpty {
                Text(config.headline)
                    .font(.system(size: isPreview ? 16 : 30, weight: .semibold, design: .rounded))
                    .foregroundStyle(config.effectiveTextColor.opacity(0.9))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var photoContent: some View {
        ZStack {
            if let photo = config.customPhoto {
                Image(uiImage: photo)
                    .resizable()
                    .aspectRatio(contentMode: config.photoFillMode ? .fill : .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .id(config.widgetURLString)
                    .padding(-28)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: isPreview ? 28 : 52))
                        .foregroundStyle(config.effectiveTextColor.opacity(0.8))
                    Text("Pick a photo in ScreenLab")
                        .font(isPreview ? .caption : .headline)
                        .foregroundStyle(config.effectiveTextColor.opacity(0.8))
                }
            }

            if !config.photoOverlayText.isEmpty {
                VStack {
                    Spacer()
                    Text(config.photoOverlayText)
                        .font(.system(size: isPreview ? 15 : 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.45), in: Capsule())
                        .padding(.bottom, isPreview ? 6 : 20)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var webWidgetContent: some View {
        Group {
            if isPreview {
                VStack(spacing: 8) {
                    Image(systemName: "globe")
                        .font(.system(size: 28))
                        .foregroundStyle(config.effectiveTextColor)
                    Text("Live Web Display")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(config.effectiveTextColor)
                    Text(config.widgetURLString)
                        .font(.caption2)
                        .foregroundStyle(config.effectiveTextColor.opacity(0.75))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                SimpleWebView(urlString: config.widgetURLString)
                    .id(config.widgetURLString)
                    .padding(-28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var counterContent: some View {
        VStack(spacing: isPreview ? 8 : 16) {
            Text(config.counterTitle.isEmpty ? "COUNTER" : config.counterTitle.uppercased())
                .font(.system(size: isPreview ? 11 : 18, weight: .bold, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(config.effectiveTextColor.opacity(0.8))

            Text("\(config.counterValue)")
                .font(.system(size: isPreview ? 56 : 112, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(config.effectiveTextColor)

            if isInteractive && !isPreview {
                HStack(spacing: 16) {
                    Button {
                        config.resetCounter()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.title3.weight(.bold))
                            .frame(width: 52, height: 52)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .foregroundStyle(config.effectiveTextColor)

                    Button {
                        config.incrementCounter()
                    } label: {
                        Image(systemName: "plus")
                            .font(.title2.weight(.bold))
                            .frame(width: 72, height: 52)
                            .background(config.effectiveTextColor, in: Capsule())
                    }
                    .foregroundStyle(config.activeGradientColors.first ?? .black)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private extension OuterScreenCanvas {
    var worldClock: some View {
        TimelineView(.everyMinute) { tick in
            VStack(spacing: isPreview ? 9 : 20) {
                ForEach(["America/New_York", "Europe/London", "Asia/Tokyo", "Australia/Sydney"], id: \.self) { id in
                    if let zone = TimeZone(identifier: id) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(zone.identifier.split(separator: "/").last.map(String.init)?.replacingOccurrences(of: "_", with: " ") ?? id)
                                    .fontWeight(.semibold)
                                Text(tick.date, format: .dateTime.weekday(.wide))
                                    .opacity(0.8)
                            }
                            Spacer()
                            Text(tick.date, format: .dateTime.hour().minute())
                                .font(.system(size: isPreview ? 19 : 38, weight: .bold, design: .rounded))
                                .monospacedDigit()
                        }
                        .environment(\.timeZone, zone)
                        .font(.system(size: isPreview ? 11 : 21))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(isPreview ? 8 : 16)
                        .background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .foregroundStyle(config.effectiveTextColor)
        }
    }

    var countdown: some View {
        TimelineView(.periodic(from: .now, by: 1)) { tick in
            let remaining = max(0, Int(ceil(timerEnd - tick.date.timeIntervalSince1970)))
            VStack(spacing: isPreview ? 8 : 18) {
                Image(systemName: remaining > 0 ? "timer" : "hourglass")
                Text(timerEnd == 0 ? "Start in ScreenLab" : remaining == 0 ? "Time’s up" : "Remaining")
                Text(String(format: "%02d:%02d", remaining / 60, remaining % 60))
                    .font(.system(size: isPreview ? 50 : 104, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .foregroundStyle(config.effectiveTextColor)
        }
    }
}

private struct CryptoBoard: View {
    let compact: Bool
    private let symbols = ["BTC", "ETH", "SOL"]
    @State private var prices: [String: Decimal] = [:]
    @State private var updated: Date?
    @State private var failed = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 24) {
            Label("Crypto · USD", systemImage: "chart.line.uptrend.xyaxis")
                .font(.system(size: compact ? 16 : 30, weight: .bold))
            ForEach(symbols, id: \.self) { symbol in
                HStack {
                    Text(symbol).fontWeight(.semibold)
                    Spacer()
                    if let price = prices[symbol] {
                        Text(price, format: .currency(code: "USD").locale(Locale(identifier: "en_US")))
                            .monospacedDigit().bold()
                    } else {
                        Text("—")
                    }
                }
                .font(.system(size: compact ? 17 : 34, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(compact ? 9 : 18)
                .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 16))
            }
            if failed {
                Label(updated == nil ? "Prices unavailable" : "Stale prices", systemImage: "exclamationmark.triangle")
            }
            if let updated {
                Text("Coinbase · fetched \(updated, style: .time)")
            } else if !failed {
                Text("Fetching Coinbase prices…")
            }
        }
        .font(.system(size: compact ? 11 : 18))
        .task(id: phase) {
            guard phase == .active else { return }
            while !Task.isCancelled {
                do {
                    var next: [String: Decimal] = [:]
                    for symbol in symbols {
                        next[symbol] = try await quote(symbol)
                    }
                    try Task.checkCancellation()
                    prices = next
                    updated = .now
                    failed = false
                } catch {
                    guard !Task.isCancelled else { return }
                    failed = true
                }
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
            }
        }
    }

    private func quote(_ symbol: String) async throws -> Decimal {
        struct Response: Decodable {
            struct Quote: Decodable { let base, currency, amount: String }
            let data: Quote
        }
        guard let url = URL(string: "https://api.coinbase.com/v2/prices/\(symbol)-USD/spot") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        request.httpShouldHandleCookies = false
        let (data, response) = try await URLSession.shared.data(for: request)
        let quote = try JSONDecoder().decode(Response.self, from: data).data
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              quote.base == symbol, quote.currency == "USD",
              quote.amount.wholeMatch(of: #/[0-9]+(?:\.[0-9]+)?/#) != nil,
              let amount = Decimal(string: quote.amount, locale: Locale(identifier: "en_US_POSIX")), amount > 0
        else { throw URLError(.badServerResponse) }
        return amount
    }
}
