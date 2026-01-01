import SwiftUI

/// Isometric geometric color palette - sunset warm theme
/// Soft pastels with warm undertones for a meditative, geometric aesthetic
enum CampfireColors {
    // MARK: - Sunset Warm Palette

    /// Soft peach - primary glow, warmth, highlights
    static let peach = Color(hex: "FFB5A7")

    /// Coral - interactive elements, buttons, primary actions
    static let coral = Color(hex: "F28482")

    /// Warm cream - backgrounds, base surfaces
    static let cream = Color(hex: "FFF5EE")

    /// Dusty rose - secondary accent, muted highlights
    static let dustyRose = Color(hex: "D4A5A5")

    /// Mauve - text, depth, shadows
    static let mauve = Color(hex: "9D8189")

    /// Stone - monument surfaces, geometric blocks
    static let stone = Color(hex: "E8DDD4")

    /// Deep shadow - depth, monument shadows
    static let shadow = Color(hex: "8B7355")

    /// Soft sky - contrast accent, selected states
    static let softSky = Color(hex: "B8D4E3")

    /// Spark color - anonymous spark bubbles
    static let sparkColor = Color(hex: "FFE4D6")

    // MARK: - Semantic Colors (mapped to palette)

    /// Primary accent (coral)
    static var primary: Color { coral }

    /// Secondary accent (dusty rose)
    static var secondary: Color { dustyRose }

    /// Ember - legacy alias for coral (interactive elements)
    static var ember: Color { coral }

    /// Flame - legacy alias for peach (highlights)
    static var flame: Color { peach }

    /// Primary text (mauve)
    static var textPrimary: Color { mauve }

    /// Secondary text (dusty rose with opacity)
    static var textSecondary: Color { dustyRose.opacity(0.8) }

    /// Ash - legacy alias for mauve (text)
    static var ash: Color { mauve }

    /// Smoke - legacy alias for dusty rose (secondary)
    static var smoke: Color { dustyRose }

    /// Background (cream)
    static var background: Color { cream }

    /// Charcoal - legacy alias, now cream (backgrounds)
    static var charcoal: Color { cream }

    /// Surface - slightly warmer than background
    static var surface: Color { Color(hex: "FFF9F5") }

    /// Spark - legacy alias for peach (notifications)
    static var spark: Color { peach }

    // MARK: - Monument-specific

    /// Monument base surface
    static var monumentBase: Color { stone }

    /// Monument glow aura
    static var monumentGlow: Color { peach.opacity(0.6) }

    // MARK: - State Colors

    /// Success state - soft green
    static let success = Color(hex: "9DC88D")

    /// Warning state - warm yellow
    static let warning = Color(hex: "FFCB77")

    /// Error state - muted red
    static let error = Color(hex: "E07A5F")

    // MARK: - Adaptive Colors

    /// Primary text that adapts to context
    static var adaptiveText: Color { mauve }

    /// Background that adapts
    static var adaptiveBackground: Color { cream }
}

// MARK: - Gradients

extension CampfireColors {
    /// Sunset sky gradient - main background
    static var skyGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: "FFF5EE"),
                Color(hex: "FFE8E0"),
                Color(hex: "FFD6CC")
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Background gradient - subtle warm fade
    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [cream, Color(hex: "FFF0E8")],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// Monument glow - radial warmth
    static var monumentGlowGradient: RadialGradient {
        RadialGradient(
            colors: [peach.opacity(0.4), peach.opacity(0)],
            center: .center,
            startRadius: 0,
            endRadius: 150
        )
    }

    /// Fire gradient - legacy, now peach to coral
    static var fireGradient: LinearGradient {
        LinearGradient(
            colors: [coral, peach],
            startPoint: .bottomLeading,
            endPoint: .topTrailing
        )
    }

    /// Timer gradient - angular for hexagonal ring
    static var timerGradient: AngularGradient {
        AngularGradient(
            colors: [coral, peach, coral],
            center: .center
        )
    }
}

// MARK: - Color Hex Initializer

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)

        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
