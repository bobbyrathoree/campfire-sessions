import SwiftUI

/// Circular progress ring showing Fire time remaining
struct TTLRing: View {
    let progress: Double     // 0.0 to 1.0 (0 = full time, 1 = expired)
    let remainingText: String
    let size: CGFloat

    init(progress: Double, remainingText: String, size: CGFloat = 44) {
        self.progress = progress
        self.remainingText = remainingText
        self.size = size
    }

    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(CampfireColors.smoke.opacity(0.3), lineWidth: 3)

            // Progress ring
            Circle()
                .trim(from: 0, to: 1 - progress)
                .stroke(
                    ringColor,
                    style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(CampfireTheme.Animation.standard, value: progress)

            // Time text (only if size allows)
            if size >= 60 {
                Text(remainingText)
                    .font(CampfireTheme.Typography.caption2)
                    .foregroundColor(CampfireColors.smoke)
            }
        }
        .frame(width: size, height: size)
    }

    private var ringColor: Color {
        if progress > 0.9 {
            return CampfireColors.error
        } else if progress > 0.75 {
            return CampfireColors.warning
        } else {
            return CampfireColors.ember
        }
    }
}

/// Larger TTL display with animated pulse when low
struct TTLDisplay: View {
    let totalSeconds: Int
    let remainingSeconds: Int

    @State private var isPulsing = false

    var progress: Double {
        guard totalSeconds > 0 else { return 1.0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var remainingText: String {
        formatTime(remainingSeconds)
    }

    var isLow: Bool {
        remainingSeconds < 900 // 15 minutes
    }

    var body: some View {
        TTLRing(progress: progress, remainingText: remainingText, size: 44)
            .opacity(isPulsing && isLow ? 0.7 : 1.0)
            .animation(isLow ? CampfireTheme.Animation.pulse : .default, value: isPulsing)
            .onAppear {
                isPulsing = true
            }
    }

    private func formatTime(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60

        if hours > 0 {
            return "\(hours)h\(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m"
        } else {
            return "<1m"
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        TTLRing(progress: 0.25, remainingText: "1h 30m", size: 80)
        TTLRing(progress: 0.75, remainingText: "30m", size: 60)
        TTLRing(progress: 0.95, remainingText: "5m", size: 44)

        TTLDisplay(totalSeconds: 7200, remainingSeconds: 5400)
    }
    .padding()
    .background(CampfireColors.charcoal)
}
