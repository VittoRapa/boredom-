import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum BrutalistColor {
    private static var store: ThemeStore { ThemeStore.shared }
    private static var p: ThemePalette { store.palette }

    static var paper: Color { p.paper }
    static var surface: Color { p.surface }
    static var paperAlt: Color { p.paperAlt }
    static var ink: Color { p.ink }
    static var muted: Color { p.muted }
    static var accent: Color { store.accentColor }
    static var accentSoft: Color { store.accentSoftColor }
    static var onAccent: Color { store.onAccentColor }
    static var onInk: Color { store.onInkColor }
    static var success: Color { p.success }
    static var successSoft: Color { p.successSoft }
    static var warning: Color { p.warning }
    static var warningSoft: Color { p.warningSoft }
    static var boardLight: Color { p.boardLight }
    static var boardDark: Color { p.boardDark }
    static var boardSelect: Color { p.boardSelect }
    static var infoBlue: Color { p.info }
    static var infoBlueSoft: Color { p.infoSoft }
}

enum BrutalistFont {
    static func mono(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func display(_ size: CGFloat, weight: Font.Weight = .black) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

enum Haptics {
    static func light() {
        #if canImport(UIKit)
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
        #endif
    }

    static func medium() {
        #if canImport(UIKit)
        let gen = UIImpactFeedbackGenerator(style: .medium)
        gen.impactOccurred()
        #endif
    }

    static func success() {
        #if canImport(UIKit)
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
        #endif
    }

    static func error() {
        #if canImport(UIKit)
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.error)
        #endif
    }

    static func selection() {
        #if canImport(UIKit)
        let gen = UISelectionFeedbackGenerator()
        gen.selectionChanged()
        #endif
    }
}

// Static low-cost backdrop so Liquid Glass panels refract subtle color and grid depth at 120fps.
struct BoredomBackdrop: View {
    @EnvironmentObject private var theme: ThemeStore

    var body: some View {
        let p = theme.palette
        let accent = theme.accentColor
        let glassActive = theme.glassLevel != .off

        ZStack {
            p.paper.ignoresSafeArea()

            if glassActive {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    Circle()
                        .fill(accent.opacity(p.isDark ? 0.24 : 0.14))
                        .frame(width: w * 0.85, height: w * 0.85)
                        .position(x: w * 0.88, y: h * 0.14)
                        .blur(radius: theme.glassLevel == .strong ? 55 : 70)

                    Circle()
                        .fill(p.orbPrimary.opacity(p.isDark ? 0.65 : 0.72))
                        .frame(width: w * 0.9, height: w * 0.9)
                        .position(x: w * 0.12, y: h * 0.56)
                        .blur(radius: 65)

                    Circle()
                        .fill(p.orbSecondary.opacity(p.isDark ? 0.55 : 0.60))
                        .frame(width: w * 0.75, height: w * 0.75)
                        .position(x: w * 0.84, y: h * 0.88)
                        .blur(radius: 60)
                }
                .ignoresSafeArea()
            }

            // Faint brutalist drafting grid
            Canvas { context, size in
                let step: CGFloat = 28
                let gridColor = p.ink.opacity(p.isDark ? 0.045 : 0.035)
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(path, with: .color(gridColor), lineWidth: 0.75)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

struct BoredomLogoMark: View {
    @EnvironmentObject private var theme: ThemeStore
    var size: CGFloat = 34

    var body: some View {
        let p = theme.palette
        let accent = theme.accentColor
        let slashW = size * 0.18
        let slashH = size * 0.62

        ZStack {
            Rectangle().fill(p.isDark ? p.surface : p.ink)

            HStack(spacing: size * 0.08) {
                RoundedRectangle(cornerRadius: 0)
                    .fill(p.isDark ? p.ink : p.paper)
                    .frame(width: slashW, height: slashH)
                    .rotationEffect(.degrees(18))

                RoundedRectangle(cornerRadius: 0)
                    .fill(
                        LinearGradient(
                            colors: [accent, accent.opacity(0.76)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: slashW, height: slashH)
                    .overlay(
                        LinearGradient(
                            colors: [Color.white.opacity(0.45), Color.clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .rotationEffect(.degrees(18))
            }
        }
        .frame(width: size, height: size)
        .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
    }
}

struct BrutalistGlassModifier: ViewModifier {
    @EnvironmentObject private var theme: ThemeStore
    let fill: Color
    let border: Color
    let lineWidth: CGFloat
    let allowGlass: Bool

    func body(content: Content) -> some View {
        let glassOn = allowGlass && theme.glassLevel != .off
        let isDark = theme.palette.isDark
        let spec = theme.glassSpecOpacity
        let tintOpacity = glassOn ? theme.surfaceTintOpacity : 1.0

        content
            .background {
                if glassOn {
                    ZStack {
                        if theme.glassLevel == .strong {
                            Rectangle().fill(.ultraThinMaterial)
                        } else {
                            Rectangle().fill(.thinMaterial)
                        }
                        Rectangle().fill(fill.opacity(tintOpacity))
                        // Liquid glass specular frost gradient
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? spec * 0.45 : spec * 0.72),
                                Color.white.opacity(0.0),
                                Color.black.opacity(isDark ? 0.14 : 0.025)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                } else {
                    Rectangle().fill(fill)
                }
            }
            .overlay {
                if glassOn {
                    // Crisp inner specular rim
                    Rectangle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(spec * 0.85),
                                    Color.white.opacity(spec * 0.12),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                        .padding(lineWidth)
                }
            }
            .overlay(
                Rectangle()
                    .strokeBorder(border, lineWidth: lineWidth)
            )
    }
}

extension View {
    func brutalistBox(
        fill: Color = BrutalistColor.surface,
        border: Color = BrutalistColor.ink,
        lineWidth: CGFloat = 2
    ) -> some View {
        self.modifier(BrutalistGlassModifier(fill: fill, border: border, lineWidth: lineWidth, allowGlass: true))
    }

    func brutalistSolidBox(
        fill: Color = BrutalistColor.surface,
        border: Color = BrutalistColor.ink,
        lineWidth: CGFloat = 2
    ) -> some View {
        self.modifier(BrutalistGlassModifier(fill: fill, border: border, lineWidth: lineWidth, allowGlass: false))
    }

    func brutalistCardShadow(color: Color? = nil, offset: CGFloat = 3) -> some View {
        self.background(
            Rectangle()
                .fill(color ?? BrutalistColor.ink)
                .offset(x: offset, y: offset)
        )
    }
}

enum BrutalistButtonVariant {
    case surface
    case ink
    case accent
    case alt
    case success
}

struct BrutalistButtonStyle: ButtonStyle {
    var variant: BrutalistButtonVariant = .surface
    var minHeight: CGFloat = 44
    var fontSize: CGFloat = 12
    var borderWidth: CGFloat = 2
    var horizontalPadding: CGFloat = 10

    func makeBody(configuration: Configuration) -> some View {
        BrutalistButtonBody(
            configuration: configuration,
            variant: variant,
            minHeight: minHeight,
            fontSize: fontSize,
            borderWidth: borderWidth,
            horizontalPadding: horizontalPadding
        )
    }

    private struct BrutalistButtonBody: View {
        @Environment(\.isEnabled) private var isEnabled
        @EnvironmentObject private var theme: ThemeStore
        let configuration: Configuration
        let variant: BrutalistButtonVariant
        let minHeight: CGFloat
        let fontSize: CGFloat
        let borderWidth: CGFloat
        let horizontalPadding: CGFloat

        private var usesGlass: Bool {
            (variant == .surface || variant == .alt) && theme.glassLevel != .off && !configuration.isPressed
        }

        private var backgroundColor: Color {
            let p = theme.palette
            if configuration.isPressed && isEnabled {
                return variant == .ink ? theme.accentColor : p.ink
            }
            switch variant {
            case .surface: return p.surface
            case .ink: return p.ink
            case .accent: return theme.accentColor
            case .alt: return p.paperAlt
            case .success: return p.success
            }
        }

        private var foregroundColor: Color {
            let p = theme.palette
            if configuration.isPressed && isEnabled {
                return variant == .ink ? theme.onAccentColor : theme.onInkColor
            }
            switch variant {
            case .surface, .alt: return p.ink
            case .ink: return theme.onInkColor
            case .accent: return theme.onAccentColor
            case .success: return Color.white
            }
        }

        var body: some View {
            configuration.label
                .font(BrutalistFont.mono(fontSize, weight: .bold))
                .tracking(0.4)
                .textCase(.uppercase)
                .foregroundColor(foregroundColor)
                .padding(.horizontal, horizontalPadding)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .background {
                    if usesGlass {
                        ZStack {
                            Rectangle().fill(.ultraThinMaterial)
                            Rectangle().fill(backgroundColor.opacity(theme.surfaceTintOpacity))
                            LinearGradient(
                                colors: [Color.white.opacity(theme.glassSpecOpacity * 0.55), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                    } else {
                        Rectangle().fill(backgroundColor)
                    }
                }
                .overlay(
                    Rectangle()
                        .strokeBorder(theme.palette.ink, lineWidth: borderWidth)
                )
                .opacity(isEnabled ? 1.0 : 0.35)
                .contentShape(Rectangle())
        }
    }
}

struct BrutalistSegmented<T: Hashable>: View {
    @EnvironmentObject private var theme: ThemeStore
    let options: [(value: T, label: String)]
    @Binding var selection: T
    var height: CGFloat = 40
    var fontSize: CGFloat = 11

    var body: some View {
        let p = theme.palette
        let glassOn = theme.glassLevel != .off

        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { idx, option in
                let isSelected = selection == option.value
                Button {
                    if selection != option.value {
                        Haptics.selection()
                        selection = option.value
                    }
                } label: {
                    Text(option.label)
                        .font(BrutalistFont.mono(fontSize, weight: .bold))
                        .tracking(0.3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundColor(isSelected ? theme.onInkColor : p.ink)
                        .frame(maxWidth: .infinity, minHeight: height)
                        .background {
                            if isSelected {
                                p.ink
                            } else if glassOn {
                                ZStack {
                                    Rectangle().fill(.ultraThinMaterial)
                                    Rectangle().fill(p.surface.opacity(theme.surfaceTintOpacity))
                                }
                            } else {
                                p.surface
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .leading) {
                    if idx > 0 {
                        Rectangle()
                            .fill(p.ink)
                            .frame(width: 1.5)
                    }
                }
            }
        }
        .overlay(
            Rectangle()
                .strokeBorder(p.ink, lineWidth: 2)
        )
    }
}

enum StatusKind {
    case neutral
    case error
    case success
    case warning
    case info
}

struct BrutalistStatusBox: View {
    @EnvironmentObject private var theme: ThemeStore
    let kind: StatusKind
    let badge: String
    let title: String
    let subtitle: String?

    init(kind: StatusKind = .neutral, badge: String, title: String, subtitle: String? = nil) {
        self.kind = kind
        self.badge = badge
        self.title = title
        self.subtitle = subtitle
    }

    private var fillColor: Color {
        let p = theme.palette
        switch kind {
        case .neutral: return p.surface
        case .error: return theme.accentSoftColor
        case .success: return p.successSoft
        case .warning: return p.warningSoft
        case .info: return p.infoSoft
        }
    }

    private var borderColor: Color {
        let p = theme.palette
        switch kind {
        case .neutral: return p.ink
        case .error: return theme.accentColor
        case .success: return p.success
        case .warning: return p.warning
        case .info: return p.info
        }
    }

    private var badgeColor: Color {
        let p = theme.palette
        switch kind {
        case .neutral: return p.muted
        case .error: return theme.accentColor
        case .success: return p.success
        case .warning: return p.warning
        case .info: return p.info
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(badge.uppercased())
                .font(BrutalistFont.mono(10, weight: .bold))
                .tracking(0.8)
                .foregroundColor(badgeColor)
            Text(title.uppercased())
                .font(BrutalistFont.mono(13, weight: .bold))
                .foregroundColor(theme.palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(BrutalistFont.mono(11, weight: .regular))
                    .foregroundColor(theme.palette.ink.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .brutalistBox(fill: fillColor, border: borderColor, lineWidth: 2)
    }
}

struct BrutalistStatStrip: View {
    @EnvironmentObject private var theme: ThemeStore
    let items: [(label: String, value: String)]

    var body: some View {
        let p = theme.palette
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(item.label.uppercased())
                        .font(BrutalistFont.mono(10, weight: .bold))
                        .tracking(0.5)
                        .foregroundColor(p.muted)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(item.value)
                        .font(BrutalistFont.mono(18, weight: .bold))
                        .foregroundColor(p.ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    if idx > 0 {
                        Rectangle()
                            .fill(p.ink)
                            .frame(width: 2)
                    }
                }
            }
        }
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }
}

struct GameTopBar: View {
    @EnvironmentObject private var theme: ThemeStore
    let title: String
    let subtitle: String?
    let onBack: () -> Void
    var trailingBadge: String? = nil

    init(title: String, subtitle: String? = nil, trailingBadge: String? = nil, onBack: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.trailingBadge = trailingBadge
        self.onBack = onBack
    }

    var body: some View {
        let p = theme.palette
        HStack(spacing: 8) {
            Button {
                Haptics.light()
                onBack()
            } label: {
                Text("← HUB")
                    .font(BrutalistFont.mono(11, weight: .bold))
                    .foregroundColor(p.ink)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 38)
                    .background(p.paperAlt.opacity(theme.glassLevel == .off ? 1.0 : 0.72))
                    .overlay(Rectangle().strokeBorder(p.ink, lineWidth: 2))
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Text(title.uppercased())
                    .font(BrutalistFont.display(18, weight: .black))
                    .tracking(-0.5)
                    .foregroundColor(p.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("//")
                    .font(BrutalistFont.display(18, weight: .black))
                    .foregroundColor(theme.accentColor)
            }

            Spacer(minLength: 0)

            if let badge = trailingBadge ?? subtitle {
                Text(badge.uppercased())
                    .font(BrutalistFont.mono(10, weight: .bold))
                    .foregroundColor(p.muted)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .overlay(Rectangle().strokeBorder(p.muted, lineWidth: 1))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .brutalistBox(fill: p.surface, border: p.ink, lineWidth: 2)
    }
}

private struct ContainerWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 { value = next }
    }
}

extension View {
    func readWidth(_ onChange: @escaping (CGFloat) -> Void) -> some View {
        self
            .background(
                GeometryReader { proxy in
                    Color.clear
                        .preference(key: ContainerWidthKey.self, value: proxy.size.width)
                }
            )
            .onPreferenceChange(ContainerWidthKey.self, perform: onChange)
    }
}
