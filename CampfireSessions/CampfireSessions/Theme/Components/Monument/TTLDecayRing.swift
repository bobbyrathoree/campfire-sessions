import SwiftUI

/// Hexagonal TTL decay ring - geometric progress indicator
/// Shows remaining time as a geometric ring that decays as time passes
struct TTLDecayRing: View {
    let progress: Double        // 0.0 = full, 1.0 = expired
    let lineWidth: CGFloat
    var size: CGFloat = 200

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Background hexagon (faded)
            HexagonRing(lineWidth: lineWidth)
                .stroke(CampfireColors.stone.opacity(0.3), lineWidth: lineWidth)
                .frame(width: size, height: size)

            // Progress hexagon
            HexagonRing(lineWidth: lineWidth)
                .trim(from: 0, to: 1.0 - progress)
                .stroke(
                    progressGradient,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90)) // Start from top
                .scaleEffect(pulseScale)

            // Glow effect at current progress point
            if progress < 0.95 {
                progressGlow
            }
        }
        .onAppear {
            withAnimation(CampfireTheme.Animation.pulse) {
                pulseScale = 1.02
            }
        }
    }

    private var progressGradient: AngularGradient {
        AngularGradient(
            colors: progressColors,
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360 * (1.0 - progress))
        )
    }

    private var progressColors: [Color] {
        if progress < 0.5 {
            return [CampfireColors.coral, CampfireColors.peach, CampfireColors.coral]
        } else if progress < 0.8 {
            return [CampfireColors.dustyRose, CampfireColors.peach.opacity(0.7), CampfireColors.dustyRose]
        } else {
            return [CampfireColors.mauve, CampfireColors.dustyRose.opacity(0.5), CampfireColors.mauve]
        }
    }

    private var progressGlow: some View {
        Circle()
            .fill(CampfireColors.peach.opacity(0.6 * (1.0 - progress)))
            .frame(width: lineWidth * 2, height: lineWidth * 2)
            .blur(radius: 4)
            .offset(glowOffset)
    }

    private var glowOffset: CGSize {
        let angle = (1.0 - progress) * .pi * 2 - .pi / 2
        let radius = size / 2 - lineWidth / 2
        return CGSize(
            width: CoreGraphics.cos(angle) * radius,
            height: CoreGraphics.sin(angle) * radius
        )
    }
}

// MARK: - Hexagon Ring Shape

/// A hexagon outline shape for the ring
struct HexagonRing: Shape {
    var lineWidth: CGFloat = 4

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2 - lineWidth / 2

        for i in 0..<6 {
            let angle = CGFloat(i) / 6 * .pi * 2 - .pi / 2 // Start from top
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )

            if i == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()

        return path
    }
}

// MARK: - Compact TTL Indicator

/// Smaller hexagonal indicator for headers and lists
struct CompactTTLIndicator: View {
    let progress: Double
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            // Background
            HexagonRing(lineWidth: 2)
                .stroke(CampfireColors.stone.opacity(0.3), lineWidth: 2)
                .frame(width: size, height: size)

            // Progress
            HexagonRing(lineWidth: 2)
                .trim(from: 0, to: 1.0 - progress)
                .stroke(progressColor, lineWidth: 2)
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))

            // Center fill based on progress
            Hexagon()
                .fill(progressColor.opacity(0.15))
                .frame(width: size * 0.6, height: size * 0.6)
        }
    }

    private var progressColor: Color {
        if progress < 0.5 {
            return CampfireColors.coral
        } else if progress < 0.8 {
            return CampfireColors.dustyRose
        } else {
            return CampfireColors.mauve
        }
    }
}

// MARK: - Timer Display Ring

/// TTL ring with time display in center
struct TimerDisplayRing: View {
    let progress: Double
    let remainingTime: TimeInterval
    var size: CGFloat = 200

    var body: some View {
        ZStack {
            TTLDecayRing(
                progress: progress,
                lineWidth: 6,
                size: size
            )

            VStack(spacing: CampfireTheme.Spacing.xs) {
                Text(timeString)
                    .font(CampfireTheme.Typography.timer)
                    .foregroundColor(CampfireColors.mauve)
                    .monospacedDigit()

                Text("remaining")
                    .font(CampfireTheme.Typography.caption)
                    .foregroundColor(CampfireColors.dustyRose)
            }
        }
    }

    private var timeString: String {
        let hours = Int(remainingTime) / 3600
        let minutes = Int(remainingTime) / 60 % 60
        let seconds = Int(remainingTime) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Hourglass Metaphor View

/// Alternative visualization using hourglass metaphor
struct HourglassView: View {
    let progress: Double // 0.0 = full, 1.0 = empty
    var size: CGFloat = 80

    @State private var sandOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Hourglass outline
                hourglassShape(width: w, height: h)
                    .stroke(CampfireColors.stone, lineWidth: 2)

                // Sand in top chamber (decreases with progress)
                sandChamber(width: w, height: h, isTop: true)
                    .fill(CampfireColors.peach.opacity(0.8))
                    .clipShape(hourglassClip(width: w, height: h, isTop: true))
                    .scaleEffect(y: 1.0 - progress, anchor: .bottom)

                // Sand in bottom chamber (increases with progress)
                sandChamber(width: w, height: h, isTop: false)
                    .fill(CampfireColors.coral.opacity(0.7))
                    .clipShape(hourglassClip(width: w, height: h, isTop: false))
                    .scaleEffect(y: progress, anchor: .bottom)

                // Falling sand stream
                if progress > 0 && progress < 1.0 {
                    Rectangle()
                        .fill(CampfireColors.peach)
                        .frame(width: 2, height: h * 0.1)
                        .offset(y: sandOffset)
                        .opacity(0.8)
                }
            }
        }
        .frame(width: size, height: size * 1.5)
        .onAppear {
            withAnimation(CampfireTheme.Animation.slow.repeatForever(autoreverses: false)) {
                sandOffset = size * 0.3
            }
        }
    }

    private func hourglassShape(width: CGFloat, height: CGFloat) -> Path {
        var path = Path()
        let midY = height / 2
        let neckWidth: CGFloat = width * 0.15

        // Top chamber
        path.move(to: CGPoint(x: 0, y: 0))
        path.addLine(to: CGPoint(x: width, y: 0))
        path.addLine(to: CGPoint(x: width / 2 + neckWidth, y: midY))
        path.addLine(to: CGPoint(x: width / 2 - neckWidth, y: midY))
        path.closeSubpath()

        // Bottom chamber
        path.move(to: CGPoint(x: width / 2 - neckWidth, y: midY))
        path.addLine(to: CGPoint(x: width / 2 + neckWidth, y: midY))
        path.addLine(to: CGPoint(x: width, y: height))
        path.addLine(to: CGPoint(x: 0, y: height))
        path.closeSubpath()

        return path
    }

    private func sandChamber(width: CGFloat, height: CGFloat, isTop: Bool) -> Path {
        let midY = height / 2
        let inset: CGFloat = 4

        if isTop {
            var path = Path()
            path.addRect(CGRect(x: inset, y: inset, width: width - inset * 2, height: midY - inset))
            return path
        } else {
            var path = Path()
            path.addRect(CGRect(x: inset, y: midY, width: width - inset * 2, height: midY - inset))
            return path
        }
    }

    private func hourglassClip(width: CGFloat, height: CGFloat, isTop: Bool) -> some Shape {
        HourglassClipShape(width: width, height: height, isTop: isTop)
    }
}

struct HourglassClipShape: Shape {
    let width: CGFloat
    let height: CGFloat
    let isTop: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midY = height / 2
        let neckWidth: CGFloat = width * 0.15
        let inset: CGFloat = 2

        if isTop {
            path.move(to: CGPoint(x: inset, y: inset))
            path.addLine(to: CGPoint(x: width - inset, y: inset))
            path.addLine(to: CGPoint(x: width / 2 + neckWidth - inset, y: midY - inset))
            path.addLine(to: CGPoint(x: width / 2 - neckWidth + inset, y: midY - inset))
            path.closeSubpath()
        } else {
            path.move(to: CGPoint(x: width / 2 - neckWidth + inset, y: midY + inset))
            path.addLine(to: CGPoint(x: width / 2 + neckWidth - inset, y: midY + inset))
            path.addLine(to: CGPoint(x: width - inset, y: height - inset))
            path.addLine(to: CGPoint(x: inset, y: height - inset))
            path.closeSubpath()
        }

        return path
    }
}

// MARK: - Previews

#Preview("TTL Decay Ring") {
    VStack(spacing: 40) {
        TTLDecayRing(progress: 0.0, lineWidth: 6)
            .frame(width: 150, height: 150)

        TTLDecayRing(progress: 0.3, lineWidth: 6)
            .frame(width: 150, height: 150)

        TTLDecayRing(progress: 0.7, lineWidth: 6)
            .frame(width: 150, height: 150)

        TTLDecayRing(progress: 0.95, lineWidth: 6)
            .frame(width: 150, height: 150)
    }
    .padding()
    .background(CampfireColors.cream)
}

#Preview("Compact TTL") {
    HStack(spacing: 20) {
        CompactTTLIndicator(progress: 0.0)
        CompactTTLIndicator(progress: 0.5)
        CompactTTLIndicator(progress: 0.85)
    }
    .padding()
    .background(CampfireColors.cream)
}

#Preview("Timer Display Ring") {
    VStack(spacing: 40) {
        TimerDisplayRing(progress: 0.25, remainingTime: 2700)
        TimerDisplayRing(progress: 0.75, remainingTime: 450)
    }
    .padding()
    .background(CampfireColors.cream)
}

#Preview("Hourglass") {
    HStack(spacing: 30) {
        HourglassView(progress: 0.1)
        HourglassView(progress: 0.5)
        HourglassView(progress: 0.9)
    }
    .padding()
    .background(CampfireColors.cream)
}
