import SwiftUI

/// Badge showing member count ("4 gathered")
struct MemberCountBadge: View {
    let count: Int

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.xs) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 12))
            Text("\(count) gathered")
                .font(CampfireTheme.Typography.caption)
        }
        .foregroundColor(CampfireColors.smoke)
        .padding(.horizontal, CampfireTheme.Spacing.sm)
        .padding(.vertical, CampfireTheme.Spacing.xs)
        .background(CampfireColors.surface)
        .cornerRadius(CampfireTheme.CornerRadius.badge)
    }
}

/// Avatar circle for a member
struct MemberAvatar: View {
    let displayName: String
    let size: CGFloat
    let color: Color

    init(displayName: String, size: CGFloat = 32, color: Color? = nil) {
        self.displayName = displayName
        self.size = size
        // Generate consistent color from name
        self.color = color ?? Self.colorForName(displayName)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(color)

            Text(initials)
                .font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }

    private var initials: String {
        let words = displayName.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        } else {
            return String(displayName.prefix(2)).uppercased()
        }
    }

    private static func colorForName(_ name: String) -> Color {
        let colors: [Color] = [
            CampfireColors.ember,
            CampfireColors.flame,
            Color(hex: "4CAF50"),
            Color(hex: "2196F3"),
            Color(hex: "9C27B0"),
            Color(hex: "FF5722"),
        ]
        let hash = abs(name.hashValue)
        return colors[hash % colors.count]
    }
}

/// Row showing member info
struct MemberRow: View {
    let member: Member
    let isCurrentUser: Bool

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.md) {
            MemberAvatar(displayName: member.displayName)

            VStack(alignment: .leading, spacing: CampfireTheme.Spacing.xxs) {
                HStack {
                    Text(member.displayName)
                        .font(CampfireTheme.Typography.headline)
                        .foregroundColor(CampfireColors.adaptiveText)

                    if isCurrentUser {
                        Text("(you)")
                            .font(CampfireTheme.Typography.caption)
                            .foregroundColor(CampfireColors.smoke)
                    }
                }

                Text("Joined \(member.joinedAt.formatted(.relative(presentation: .named)))")
                    .font(CampfireTheme.Typography.caption)
                    .foregroundColor(CampfireColors.smoke)
            }

            Spacer()
        }
        .padding(.vertical, CampfireTheme.Spacing.sm)
    }
}

/// Horizontal stack of member avatars
struct MemberAvatarStack: View {
    let members: [Member]
    let maxVisible: Int
    let avatarSize: CGFloat

    init(members: [Member], maxVisible: Int = 4, avatarSize: CGFloat = 28) {
        self.members = members
        self.maxVisible = maxVisible
        self.avatarSize = avatarSize
    }

    var body: some View {
        HStack(spacing: -avatarSize * 0.3) {
            ForEach(visibleMembers) { member in
                MemberAvatar(displayName: member.displayName, size: avatarSize)
                    .overlay(
                        Circle()
                            .stroke(CampfireColors.charcoal, lineWidth: 2)
                    )
            }

            if overflowCount > 0 {
                ZStack {
                    Circle()
                        .fill(CampfireColors.surface)

                    Text("+\(overflowCount)")
                        .font(.system(size: avatarSize * 0.35, weight: .semibold))
                        .foregroundColor(CampfireColors.smoke)
                }
                .frame(width: avatarSize, height: avatarSize)
                .overlay(
                    Circle()
                        .stroke(CampfireColors.charcoal, lineWidth: 2)
                )
            }
        }
    }

    private var visibleMembers: [Member] {
        Array(members.prefix(maxVisible))
    }

    private var overflowCount: Int {
        max(0, members.count - maxVisible)
    }
}

#Preview {
    VStack(spacing: 20) {
        MemberCountBadge(count: 4)

        HStack {
            MemberAvatar(displayName: "Alice Smith")
            MemberAvatar(displayName: "Bob")
            MemberAvatar(displayName: "Charlie Brown")
        }

        MemberAvatarStack(members: [
            Member.create(displayName: "Alice"),
            Member.create(displayName: "Bob"),
            Member.create(displayName: "Charlie"),
            Member.create(displayName: "Dave"),
            Member.create(displayName: "Eve"),
        ])

        MemberRow(
            member: Member.create(displayName: "Alice Smith"),
            isCurrentUser: true
        )
    }
    .padding()
    .background(CampfireColors.charcoal)
}
