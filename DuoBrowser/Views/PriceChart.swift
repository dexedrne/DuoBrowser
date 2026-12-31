import Charts
import SwiftUI

private enum Coin: String, CaseIterable {
    case BTC, ETH, SOL, XRP, DOGE
}

private enum Span: String, CaseIterable {
    case hour = "1H", day = "24H", week = "7D", month = "30D"

    var interval: Int {
        switch self {
        case .hour: 60
        case .day: 900
        case .week: 3600
        case .month: 21600
        }
    }

    var count: Int {
        switch self {
        case .hour: 60
        case .day: 96
        case .week: 168
        case .month: 120
        }
    }
}

struct ChartControls: View {
    @AppStorage("chartCoin") private var coin = Coin.BTC
    @AppStorage("chartSpan") private var span = Span.day
    @AppStorage("chartCandles") private var candles = false
    @AppStorage("chartCycle") private var cycle = false

    var body: some View {
        Picker("Coin", selection: $coin) {
            ForEach(Coin.allCases, id: \.self) { Text($0.rawValue) }
        }
        .pickerStyle(.menu)
        Picker("Range", selection: $span) {
            ForEach(Span.allCases, id: \.self) { Text($0.rawValue) }
        }
        .pickerStyle(.menu)
        Toggle("Candlesticks", isOn: $candles)
        Toggle("Cycle Coins", isOn: $cycle)
    }
}

struct Candle: Identifiable {
    let id: Date
    let low, high, open, close: Double

    init?(_ row: [Double]) {
        guard row.count >= 5, row.prefix(5).allSatisfy({ $0.isFinite && $0 > 0 }),
              row[1] <= min(row[3], row[4]), row[2] >= max(row[3], row[4]) else { return nil }
        id = Date(timeIntervalSince1970: row[0])
        (low, high, open, close) = (row[1], row[2], row[3], row[4])
    }
}

struct PriceChart: View {
    let compact: Bool
    @AppStorage("chartCoin") private var coin = Coin.BTC
    @AppStorage("chartSpan") private var span = Span.day
    @AppStorage("chartCandles") private var candles = false
    @AppStorage("chartCycle") private var cycle = false
    @Environment(\.scenePhase) private var phase
    private struct Snapshot {
        let rows: [Candle]
        let fetched: Date
    }

    // At most one in-memory history per coin and range. Never reuse a different market's prices.
    @MainActor private static var cache: [String: Snapshot] = [:]
    @State private var snapshot: Snapshot?
    private var rows: [Candle] { snapshot?.rows ?? [] }
    @State private var failed = false
    @State private var offset = 0

    private var symbol: Coin {
        let coins = Coin.allCases
        return coins[((coins.firstIndex(of: coin) ?? 0) + offset) % coins.count]
    }

    private let up = Color(red: 0.23, green: 0.91, blue: 0.70)
    private let down = Color(red: 1, green: 0.40, blue: 0.47)

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 13) {
            HStack {
                Text("\(symbol.rawValue) / USD").bold()
                Text(span.rawValue)
                    .padding(.horizontal, compact ? 8 : 14)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.12), in: Capsule())
                Spacer()
            }
            if let first = rows.first, let last = rows.last, let fetched = snapshot?.fetched {
                let change = last.close / first.open - 1
                let tint = change >= 0 ? up : down
                HStack {
                    Text(last.close, format: .currency(code: "USD").locale(Locale(identifier: "en_US")).precision(.fractionLength(last.close < 10 ? 4 : 2)))
                        .font(.system(size: compact ? 25 : 48, weight: .bold, design: .rounded))
                    Spacer()
                    Text(change, format: .percent.precision(.fractionLength(2)).sign(strategy: .always()))
                        .foregroundStyle(tint).bold()
                }
                if !compact, let low = rows.map(\.low).min(), let high = rows.map(\.high).max() {
                    HStack {
                        Text("Low  \(low, format: .number.precision(.fractionLength(low < 10 ? 4 : 2)))")
                        Spacer()
                        Text("High  \(high, format: .number.precision(.fractionLength(high < 10 ? 4 : 2)))")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.secondary)
                }
                plot(tint: tint)
                HStack {
                    Text(first.id, format: .dateTime.month(.abbreviated).day().hour().minute())
                    Spacer()
                    Text("Coinbase · \(fetched, style: .time)")
                }
                .font(.system(size: compact ? 10 : 16))
                .foregroundStyle(.secondary)
                if failed || Date.now.timeIntervalSince(fetched) > 90 || fetched.timeIntervalSince(last.id) > Double(span.interval + 180) {
                    Label("Delayed data", systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                }
            } else {
                Spacer()
                if failed { Text("Prices unavailable · retrying") }
                else { ProgressView("Loading prices…") }
                Spacer()
            }
        }
        .padding(.vertical, compact ? 10 : 30)
        .font(.system(size: compact ? 12 : 21, weight: .medium))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .task(id: "\(coin.rawValue)-\(span.rawValue)-\(cycle)-\(phase)") {
            guard phase == .active else { return }
            offset = 0
            while !Task.isCancelled {
                let key = symbol.rawValue + "-" + span.rawValue
                snapshot = Self.cache[key]
                failed = false
                repeat {
                    do {
                        let values = try await Self.history(symbol, span)
                        try Task.checkCancellation()
                        let fresh = Snapshot(rows: values, fetched: .now)
                        Self.cache[key] = fresh
                        snapshot = fresh
                        failed = false
                    } catch {
                        guard !Task.isCancelled else { return }
                        failed = true
                    }
                    do { try await Task.sleep(for: .seconds(cycle ? 30 : 60)) } catch { return }
                } while !cycle
                offset = (offset + 1) % Coin.allCases.count
            }
        }
    }

    private func plot(tint: Color) -> some View {
        let low = rows.map(\.low).min() ?? 0
        let high = rows.map(\.high).max() ?? 1
        let pad = max((high - low) * 0.08, high * 0.00001)
        return Chart {
            if let latest = rows.last {
                RuleMark(y: .value("Last close", latest.close))
                    .foregroundStyle(tint.opacity(0.65))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }
            ForEach(rows) { bar in
                if candles {
                    let color = bar.close >= bar.open ? up : down
                    RuleMark(x: .value("Time", bar.id), yStart: .value("Low", bar.low), yEnd: .value("High", bar.high))
                        .lineStyle(StrokeStyle(lineWidth: 0.7))
                        .foregroundStyle(color)
                    RectangleMark(x: .value("Time", bar.id), yStart: .value("Open", bar.open), yEnd: .value("Close", bar.close), width: .ratio(0.8))
                        .foregroundStyle(color)
                } else {
                    AreaMark(x: .value("Time", bar.id), yStart: .value("Base", low - pad), yEnd: .value("Close", bar.close))
                        .foregroundStyle(LinearGradient(colors: [tint.opacity(0.32), tint.opacity(0)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Time", bar.id), y: .value("Close", bar.close))
                        .lineStyle(StrokeStyle(lineWidth: compact ? 1.5 : 2.5))
                        .foregroundStyle(tint)
                }
            }
        }
        .chartYScale(domain: (low - pad)...(high + pad))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) {
                AxisGridLine(stroke: StrokeStyle(dash: [3, 4]))
                AxisValueLabel()
            }
        }
    }

    static func bitcoinDay() async throws -> [Candle] {
        try await history(.BTC, .day)
    }

    private static func history(_ coin: Coin, _ span: Span) async throws -> [Candle] {
        guard let url = URL(string: "https://api.exchange.coinbase.com/products/\(coin.rawValue)-USD/candles?granularity=\(span.interval)") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.httpShouldHandleCookies = false
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let values = try JSONDecoder().decode([[Double]].self, from: data).compactMap(Candle.init).sorted { $0.id < $1.id }
        guard let last = values.last, last.id <= Date.now else { throw URLError(.cannotParseResponse) }
        let start = last.id.addingTimeInterval(-Double((span.count - 1) * span.interval))
        let window = values.filter { $0.id >= start }
        guard window.count >= 2 else { throw URLError(.cannotParseResponse) }
        return window
    }
}
