import SwiftUI

/// The central geometric monument - the heart of the gathering space
/// Replaces the fire visual with an isometric monument that responds to activity
struct MonumentView: View {
    let activityLevel: Double      // 0.0 to 1.0 - affects glow intensity
    let ttlProgress: Double        // 0.0 to 1.0 - affects opacity/dimming (1.0 = expired)
    let memberCount: Int

    @State private var glowPhase: Bool = false
    @State private var floatOffset: CGFloat = 0

    var body: some View {
        ZStack {
            // Glow aura (responds to activity)
            glowLayer

            // Main monument structure
            monumentStructure

            // Activity indicator particles
            if activityLevel > 0.3 {
                activityParticles
            }
        }
        .onAppear {
            withAnimation(CampfireTheme.Animation.pulse) {
                glowPhase = true
            }
            withAnimation(CampfireTheme.Animation.float) {
                floatOffset = -8
            }
        }
    }

    // MARK: - Glow Layer

    private var glowLayer: some View {
        ZStack {
            // Outer soft glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            CampfireColors.peach.opacity(0.3 * glowIntensity),
                            CampfireColors.peach.opacity(0.1 * glowIntensity),
                            CampfireColors.peach.opacity(0)
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 140
                    )
                )
                .frame(width: 280, height: 280)
                .scaleEffect(glowPhase ? 1.08 : 0.95)
                .blur(radius: 10)

            // Inner warm glow
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            CampfireColors.coral.opacity(0.25 * glowIntensity),
                            CampfireColors.coral.opacity(0)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 80
                    )
                )
                .frame(width: 160, height: 100)
                .offset(y: 40)
                .blur(radius: 8)
        }
    }

    private var glowIntensity: Double {
        let baseIntensity = max(0.3, 1.0 - ttlProgress * 0.7)
        let activityBoost = activityLevel * 0.3
        return min(1.0, baseIntensity + activityBoost)
    }

    // MARK: - Monument Structure

    private var monumentStructure: some View {
        StackedMonument(activityLevel: activityLevel, ttlProgress: ttlProgress)
            .frame(width: 180, height: 200)
            .offset(y: floatOffset)
    }

    // MARK: - Activity Particles

    private var activityParticles: some View {
        ForEach(0..<3, id: \.self) { index in
            Circle()
                .fill(CampfireColors.peach.opacity(0.6))
                .frame(width: 4, height: 4)
                .offset(
                    x: CGFloat.random(in: -30...30),
                    y: CGFloat.random(in: -60...(-20))
                )
                .opacity(glowPhase ? 0.8 : 0.2)
                .animation(
                    CampfireTheme.Animation.slow
                        .repeatForever(autoreverses: true)
                        .delay(Double(index) * 0.5),
                    value: glowPhase
                )
        }
    }
}

// MARK: - Monument with Members

/// Monument view with member avatars arranged around the base
struct MonumentWithMembers: View {
    let activityLevel: Double
    let ttlProgress: Double
    let members: [Member]

    var body: some View {
        ZStack {
            // Central monument
            MonumentView(
                activityLevel: activityLevel,
                ttlProgress: ttlProgress,
                memberCount: members.count
            )

            // Member ring around base
            memberRing
        }
    }

    private var memberRing: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.78)
            let radius: CGFloat = 90
            let visibleMembers = Array(members.prefix(6))

            ForEach(Array(visibleMembers.enumerated()), id: \.element.id) { index, member in
                let total = max(visibleMembers.count, 1)
                let angle = (Double(index) / Double(total)) * .pi * 2 - .pi / 2
                let x = center.x + cos(angle) * radius
                let y = center.y + sin(angle) * radius * 0.4 // Flatten for isometric

                MemberAvatar(displayName: member.displayName, size: 28)
                    .shadow(color: CampfireColors.shadow.opacity(0.2), radius: 4, y: 2)
                    .position(x: x, y: y)
            }

            // Overflow indicator
            if members.count > 6 {
                let overflowAngle = (6.0 / Double(min(members.count, 7))) * .pi * 2 - .pi / 2
                let x = center.x + cos(overflowAngle) * radius
                let y = center.y + sin(overflowAngle) * radius * 0.4

                ZStack {
                    Circle()
                        .fill(CampfireColors.dustyRose)
                    Text("+\(members.count - 6)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(CampfireColors.cream)
                }
                .frame(width: 28, height: 28)
                .shadow(color: CampfireColors.shadow.opacity(0.2), radius: 4, y: 2)
                .position(x: x, y: y)
            }
        }
    }
}

// MARK: - Compact Monument

/// Smaller monument for headers and compact views
struct CompactMonument: View {
    let ttlProgress: Double

    var body: some View {
        ZStack {
            // Subtle glow
            Circle()
                .fill(CampfireColors.monumentGlowGradient)
                .frame(width: 60, height: 60)
                .opacity(0.5)

            // Simplified monument
            MonumentSilhouette(color: CampfireColors.coral.opacity(1.0 - ttlProgress * 0.5))
                .frame(width: 32, height: 44)
        }
    }
}

// MARK: - Previews

#Preview("Monument View") {
    ZStack {
        CampfireColors.skyGradient.ignoresSafeArea()

        VStack(spacing: 60) {
            MonumentView(activityLevel: 1.0, ttlProgress: 0.0, memberCount: 4)
                .frame(width: 250, height: 250)

            MonumentView(activityLevel: 0.3, ttlProgress: 0.7, memberCount: 2)
                .frame(width: 250, height: 250)
        }
    }
}

#Preview("Monument with Members") {
    ZStack {
        CampfireColors.skyGradient.ignoresSafeArea()

        MonumentWithMembers(
            activityLevel: 0.8,
            ttlProgress: 0.2,
            members: [
                Member.create(displayName: "Alice"),
                Member.create(displayName: "Bob"),
                Member.create(displayName: "Charlie"),
                Member.create(displayName: "Diana")
            ]
        )
        .frame(width: 300, height: 320)
    }
}

#Preview("Compact Monument") {
    HStack(spacing: 20) {
        CompactMonument(ttlProgress: 0.0)
        CompactMonument(ttlProgress: 0.5)
        CompactMonument(ttlProgress: 0.9)
    }
    .padding()
    .background(CampfireColors.cream)
}
