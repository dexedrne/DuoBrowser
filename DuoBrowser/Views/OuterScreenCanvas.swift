import SwiftUI

struct OuterScreenCanvas: View {
    @Bindable var config: ScreenLabConfig
    var isInteractive: Bool = true
    var isPreview: Bool = false

    @State private var ambientPhase = false

    var body: some View {
        ZStack {
            if config.isOuterScreenEnabled {
                backgroundLayer

                contentLayer
                    .padding(isPreview ? 18 : 28)

                if config.showCornerBadge && config.mode != .webWidget {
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
