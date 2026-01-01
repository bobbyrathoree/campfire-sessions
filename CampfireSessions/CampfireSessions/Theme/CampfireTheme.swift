import SwiftUI

/// Isometric geometric design system
/// Meditative typography, generous spacing, slow animations
enum CampfireTheme {
    // MARK: - Typography (lighter weights, rounded feel)

    enum Typography {
        /// Large title - light weight for elegance
        static var largeTitle: Font {
            .system(size: 32, weight: .light, design: .rounded)
        }

        /// Title - section headers
        static var title: Font {
            .system(size: 26, weight: .light, design: .rounded)
        }

        /// Title 2 - feature headers
        static var title2: Font {
            .system(size: 22, weight: .regular, design: .rounded)
        }

        /// Title 3 - card headers
        static var title3: Font {
            .system(size: 20, weight: .regular, design: .rounded)
        }

        /// Headline - emphasized text
        static var headline: Font {
            .system(size: 17, weight: .medium, design: .rounded)
        }

        /// Body text
        static var body: Font {
            .system(size: 16, weight: .regular, design: .default)
        }

        /// Callout
        static var callout: Font {
            .system(size: 15, weight: .regular, design: .default)
        }

        /// Subheadline
        static var subheadline: Font {
            .system(size: 14, weight: .regular, design: .default)
        }

        /// Footnote
        static var footnote: Font {
            .system(size: 13, weight: .regular, design: .default)
        }

        /// Caption
        static var caption: Font {
            .system(size: 12, weight: .regular, design: .default)
        }

        /// Caption 2
        static var caption2: Font {
            .system(size: 11, weight: .regular, design: .default)
        }

        /// Monospaced (for code snippets)
        static var mono: Font {
            .system(size: 14, weight: .regular, design: .monospaced)
        }

        /// Timer display - large, light
        static var timer: Font {
            .system(size: 56, weight: .ultraLight, design: .rounded)
        }

        /// Badge text
        static var badge: Font {
            .system(size: 12, weight: .medium, design: .rounded)
        }
    }

    // MARK: - Spacing (generous, breathing room)

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 48

        /// Standard padding for cards (generous)
        static var cardPadding: CGFloat { xl }

        /// Standard padding for screen edges
        static var screenPadding: CGFloat { xl }

        /// Spacing between list items
        static var listSpacing: CGFloat { md }

        /// Spacing between sections
        static var sectionSpacing: CGFloat { xxl }
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let sm: CGFloat = 4
        static let md: CGFloat = 8
        static let lg: CGFloat = 12
        static let xl: CGFloat = 16
        static let xxl: CGFloat = 24

        /// Standard card corner radius
        static var card: CGFloat { xl }

        /// Button corner radius
        static var button: CGFloat { xxl }

        /// Badge corner radius
        static var badge: CGFloat = 8

        /// Full round (for circular elements)
        static var full: CGFloat { 9999 }
    }

    // MARK: - Shadows (soft, diffuse)

    enum Shadow {
        static func soft(color: Color = CampfireColors.shadow, radius: CGFloat = 12, y: CGFloat = 6) -> some View {
            color.opacity(0.15)
                .shadow(radius: radius, x: 0, y: y)
        }

        static func glow(color: Color = CampfireColors.peach) -> some View {
            color.opacity(0.25)
                .blur(radius: 16)
        }

        static func card(_ color: Color = CampfireColors.shadow) -> some View {
            color.opacity(0.1)
                .shadow(radius: 8, x: 0, y: 4)
        }
    }

    // MARK: - Animation (meditative, slow)

    enum Animation {
        /// Standard meditative animation - slow, gentle (0.6s)
        static let standard: SwiftUI.Animation = .easeInOut(duration: 0.6)

        /// Quick but still smooth (0.35s)
        static let quick: SwiftUI.Animation = .easeInOut(duration: 0.35)

        /// Slow, contemplative (1.0s)
        static let slow: SwiftUI.Animation = .easeInOut(duration: 1.0)

        /// Extra slow for background elements (2.0s)
        static let glacial: SwiftUI.Animation = .easeInOut(duration: 2.0)

        /// Gentle spring for interactive elements
        static let gentleSpring: SwiftUI.Animation = .spring(
            response: 0.8,
            dampingFraction: 0.8
        )

        /// Floating animation for sparks (3s loop)
        static let float: SwiftUI.Animation = .easeInOut(duration: 3.0)
            .repeatForever(autoreverses: true)

        /// Glow pulse - very slow (2.5s loop)
        static let pulse: SwiftUI.Animation = .easeInOut(duration: 2.5)
            .repeatForever(autoreverses: true)

        /// Fade in entrance (0.5s)
        static let fadeIn: SwiftUI.Animation = .easeOut(duration: 0.5)

        /// Fade out exit (0.4s)
        static let fadeOut: SwiftUI.Animation = .easeIn(duration: 0.4)
    }
}

// MARK: - View Modifiers

extension View {
    /// Apply card styling with soft shadow
    func monumentCard() -> some View {
        self
            .padding(CampfireTheme.Spacing.cardPadding)
            .background(CampfireColors.surface)
            .cornerRadius(CampfireTheme.CornerRadius.card)
            .shadow(color: CampfireColors.shadow.opacity(0.1), radius: 8, y: 4)
    }

    /// Apply primary button styling (coral capsule)
    func campfirePrimaryButton() -> some View {
        self
            .font(CampfireTheme.Typography.headline)
            .foregroundColor(CampfireColors.cream)
            .padding(.horizontal, CampfireTheme.Spacing.xl)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(CampfireColors.coral)
            .cornerRadius(CampfireTheme.CornerRadius.button)
            .shadow(color: CampfireColors.coral.opacity(0.3), radius: 8, y: 4)
    }

    /// Apply secondary button styling
    func campfireSecondaryButton() -> some View {
        self
            .font(CampfireTheme.Typography.headline)
            .foregroundColor(CampfireColors.coral)
            .padding(.horizontal, CampfireTheme.Spacing.xl)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(CampfireColors.coral.opacity(0.12))
            .cornerRadius(CampfireTheme.CornerRadius.button)
    }

    /// Apply badge styling
    func campfireBadge() -> some View {
        self
            .font(CampfireTheme.Typography.badge)
            .foregroundColor(CampfireColors.cream)
            .padding(.horizontal, CampfireTheme.Spacing.sm)
            .padding(.vertical, CampfireTheme.Spacing.xs)
            .background(CampfireColors.coral)
            .cornerRadius(CampfireTheme.CornerRadius.badge)
    }

    /// Apply soft glow effect
    func monumentGlow(color: Color = CampfireColors.peach, radius: CGFloat = 20) -> some View {
        self.shadow(color: color.opacity(0.4), radius: radius)
    }
}
