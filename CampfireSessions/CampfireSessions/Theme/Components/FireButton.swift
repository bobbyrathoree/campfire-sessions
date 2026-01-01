import SwiftUI

/// Primary action button with campfire styling
struct FireButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: CampfireTheme.Spacing.sm) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .campfirePrimaryButton()
        }
    }
}

/// Secondary action button
struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: CampfireTheme.Spacing.sm) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .campfireSecondaryButton()
        }
    }
}

/// Icon button
struct IconButton: View {
    let icon: String
    let size: CGFloat
    let color: Color
    let action: () -> Void

    init(_ icon: String, size: CGFloat = 24, color: Color = CampfireColors.ember, action: @escaping () -> Void) {
        self.icon = icon
        self.size = size
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size, weight: .medium))
                .foregroundColor(color)
                .frame(width: size + 16, height: size + 16)
                .contentShape(Rectangle())
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        FireButton("Light a Fire", icon: "flame.fill") {
            print("Tapped")
        }

        SecondaryButton("Join", icon: "person.badge.plus") {
            print("Tapped")
        }

        HStack {
            IconButton("plus.circle.fill") { print("Add") }
            IconButton("xmark.circle.fill", color: CampfireColors.smoke) { print("Close") }
        }
    }
    .padding()
    .background(CampfireColors.charcoal)
}
