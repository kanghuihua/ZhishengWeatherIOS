import SwiftUI

enum InterfaceStyle: String, CaseIterable, Identifiable {
    case clearSky = "澄空"
    case classic = "经典终端"
    var id: String { rawValue }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "跟随系统"
    case light = "浅色"
    case dark = "深色"
    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct SkyTheme {
    var style: InterfaceStyle
    var isDark: Bool
    var weatherCode: Int
    var isDay: Bool

    var background: LinearGradient {
        if style == .classic {
            return LinearGradient(
                colors: [Color(red: 0.02, green: 0.05, blue: 0.07), Color(red: 0.01, green: 0.03, blue: 0.05)],
                startPoint: .top, endPoint: .bottom
            )
        }
        if WeatherCode.isRain(weatherCode) {
            return LinearGradient(
                colors: isDark
                    ? [Color(red: 0.07, green: 0.12, blue: 0.19), Color(red: 0.11, green: 0.18, blue: 0.25)]
                    : [Color(red: 0.72, green: 0.81, blue: 0.89), Color(red: 0.90, green: 0.94, blue: 0.97)],
                startPoint: .top, endPoint: .bottom
            )
        }
        if !isDay {
            return LinearGradient(
                colors: [Color(red: 0.06, green: 0.10, blue: 0.18), Color(red: 0.13, green: 0.20, blue: 0.30)],
                startPoint: .top, endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: isDark
                ? [Color(red: 0.08, green: 0.14, blue: 0.23), Color(red: 0.16, green: 0.25, blue: 0.36)]
                : [Color(red: 0.78, green: 0.88, blue: 0.96), Color(red: 0.94, green: 0.97, blue: 0.99)],
            startPoint: .top, endPoint: .bottom
        )
    }

    var foreground: Color {
        if style == .classic { return Color(red: 0.88, green: 0.96, blue: 0.97) }
        return (isDark || !isDay) ? .white : Color(red: 0.08, green: 0.13, blue: 0.19)
    }

    var secondary: Color { foreground.opacity(0.62) }

    var card: Color {
        if style == .classic { return Color.white.opacity(0.045) }
        return (isDark || !isDay) ? Color.white.opacity(0.10) : Color.white.opacity(0.58)
    }

    var cardStroke: Color {
        style == .classic ? Color.cyan.opacity(0.28) : Color.white.opacity(isDark ? 0.14 : 0.65)
    }

    var accent: Color {
        style == .classic ? Color(red: 0.25, green: 0.88, blue: 1.0) : Color(red: 0.10, green: 0.48, blue: 0.78)
    }

    var warm: Color { Color(red: 1.0, green: 0.62, blue: 0.20) }

    func font(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        style == .classic
            ? .system(size: size, weight: weight, design: .monospaced)
            : .system(size: size, weight: weight, design: .default)
    }
}

private struct SkyThemeKey: EnvironmentKey {
    static let defaultValue = SkyTheme(style: .clearSky, isDark: false, weatherCode: 0, isDay: true)
}

extension EnvironmentValues {
    var skyTheme: SkyTheme {
        get { self[SkyThemeKey.self] }
        set { self[SkyThemeKey.self] = newValue }
    }
}

struct GlassCard<Content: View>: View {
    @Environment(\.skyTheme) private var theme
    var padding: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(theme.card, in: RoundedRectangle(cornerRadius: theme.style == .classic ? 4 : 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.style == .classic ? 4 : 22, style: .continuous)
                    .stroke(theme.cardStroke, lineWidth: 1)
            )
    }
}

struct SectionTitle: View {
    @Environment(\.skyTheme) private var theme
    var title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(theme.style == .classic ? "// \(title)" : title)
                .font(theme.font(17, weight: .semibold))
                .foregroundStyle(theme.foreground)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(theme.font(12))
                    .foregroundStyle(theme.secondary)
            }
        }
    }
}
