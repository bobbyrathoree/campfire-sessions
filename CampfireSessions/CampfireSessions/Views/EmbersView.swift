import SwiftUI

/// Shared timer view with geometric hexagonal styling
struct EmbersView: View {
    @EnvironmentObject var viewModel: FireViewModel

    @State private var showingDurationPicker = false
    @State private var pulseScale: CGFloat = 1.0

    let presetDurations = [
        (5, "5 min"),
        (10, "10 min"),
        (15, "15 min"),
        (25, "25 min"),
        (30, "30 min"),
        (45, "45 min"),
        (60, "1 hour")
    ]

    var body: some View {
        ZStack {
            CampfireColors.cream.ignoresSafeArea()

            VStack(spacing: CampfireTheme.Spacing.xxl) {
                Spacer()

                // Hexagonal timer display
                timerDisplay

                Spacer()

                // Controls
                timerControls

                Spacer()
            }
            .padding(CampfireTheme.Spacing.screenPadding)
        }
        .sheet(isPresented: $showingDurationPicker) {
            DurationPickerSheet(presets: presetDurations) { minutes in
                viewModel.startTimer(durationSeconds: minutes * 60)
                SoundManager.shared.play(.timerTick)
            }
        }
    }

    // MARK: - Timer Display

    @ViewBuilder
    private var timerDisplay: some View {
        let embers = viewModel.embersState

        ZStack {
            // Hexagonal timer ring
            TTLDecayRing(
                progress: embers.progress(),
                lineWidth: 8,
                size: 240
            )

            // Center content
            VStack(spacing: CampfireTheme.Spacing.sm) {
                // Time display
                Text(formatTime(embers.remainingSeconds()))
                    .font(CampfireTheme.Typography.timer)
                    .foregroundColor(CampfireColors.mauve)
                    .monospacedDigit()

                if !embers.isIdle {
                    // Status badge
                    HStack(spacing: CampfireTheme.Spacing.xs) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                            .scaleEffect(embers.isRunning ? pulseScale : 1.0)

                        Text(statusText)
                            .font(CampfireTheme.Typography.caption)
                            .foregroundColor(CampfireColors.dustyRose)
                    }
                }
            }

            // Hourglass accent (optional visual)
            if embers.isIdle {
                HourglassView(progress: 0.0, size: 50)
                    .offset(y: 100)
                    .opacity(0.3)
            }
        }
        .frame(width: 260, height: 260)
        .onAppear {
            startPulseAnimation()
        }
    }

    private var statusColor: Color {
        let embers = viewModel.embersState
        let progress = embers.progress()

        if progress > 0.9 {
            return CampfireColors.error
        } else if progress > 0.75 {
            return CampfireColors.warning
        } else if embers.isRunning {
            return CampfireColors.coral
        } else {
            return CampfireColors.dustyRose
        }
    }

    private var statusText: String {
        let embers = viewModel.embersState
        switch embers.timerState {
        case .idle:
            return ""
        case .running:
            return "Running"
        case .paused:
            return "Paused"
        case .completed:
            return "Complete!"
        }
    }

    // MARK: - Timer Controls

    @ViewBuilder
    private var timerControls: some View {
        let embers = viewModel.embersState

        switch embers.timerState {
        case .idle:
            // Start new timer
            MonumentButton("Start Timer", icon: "hourglass") {
                showingDurationPicker = true
            }

        case .running:
            // Pause and reset
            HStack(spacing: CampfireTheme.Spacing.xl) {
                SecondaryButton("Pause", icon: "pause.fill") {
                    viewModel.pauseTimer()
                    HapticFeedback.medium.trigger()
                }

                IconButton("stop.fill", size: 28, color: CampfireColors.dustyRose) {
                    viewModel.resetTimer()
                    HapticFeedback.light.trigger()
                }
            }

        case .paused:
            // Resume and reset
            HStack(spacing: CampfireTheme.Spacing.xl) {
                MonumentButton("Resume", icon: "play.fill") {
                    viewModel.resumeTimer()
                    HapticFeedback.medium.trigger()
                }

                IconButton("stop.fill", size: 28, color: CampfireColors.dustyRose) {
                    viewModel.resetTimer()
                    HapticFeedback.light.trigger()
                }
            }

        case .completed:
            // Timer complete
            VStack(spacing: CampfireTheme.Spacing.md) {
                // Celebration
                Text("Time's Up!")
                    .font(CampfireTheme.Typography.title2)
                    .foregroundColor(CampfireColors.coral)

                MonumentButton("New Timer", icon: "hourglass") {
                    showingDurationPicker = true
                }

                Button {
                    viewModel.resetTimer()
                } label: {
                    Text("Dismiss")
                        .font(CampfireTheme.Typography.subheadline)
                        .foregroundColor(CampfireColors.dustyRose)
                }
            }
            .onAppear {
                SoundManager.shared.play(.timerComplete)
                HapticFeedback.success.trigger()
            }
        }
    }

    // MARK: - Helpers

    private func formatTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    private func startPulseAnimation() {
        withAnimation(CampfireTheme.Animation.pulse) {
            pulseScale = 1.3
        }
    }
}

// MARK: - Secondary Button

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
                        .font(.system(size: 14, weight: .medium))
                }
                Text(title)
                    .font(CampfireTheme.Typography.headline)
            }
            .foregroundColor(CampfireColors.coral)
            .padding(.horizontal, CampfireTheme.Spacing.xl)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(
                Capsule()
                    .fill(CampfireColors.coral.opacity(0.12))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Icon Button

struct IconButton: View {
    let icon: String
    let size: CGFloat
    let color: Color
    let action: () -> Void

    init(_ icon: String, size: CGFloat = 24, color: Color = CampfireColors.mauve, action: @escaping () -> Void) {
        self.icon = icon
        self.size = size
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size))
                .foregroundColor(color)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Duration Picker Sheet

struct DurationPickerSheet: View {
    let presets: [(Int, String)]
    let onSelect: (Int) -> Void

    @Environment(\.dismiss) var dismiss

    @State private var customMinutes = 15

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: CampfireTheme.Spacing.md) {
                        // Preset options
                        ForEach(presets, id: \.0) { minutes, label in
                            Button {
                                onSelect(minutes)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(label)
                                        .font(CampfireTheme.Typography.headline)
                                        .foregroundColor(CampfireColors.mauve)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .foregroundColor(CampfireColors.dustyRose)
                                }
                                .padding(CampfireTheme.Spacing.md)
                                .background(CampfireColors.surface)
                                .cornerRadius(CampfireTheme.CornerRadius.md)
                            }
                        }

                        Divider()
                            .foregroundColor(CampfireColors.stone)
                            .padding(.vertical, CampfireTheme.Spacing.md)

                        // Custom duration
                        VStack(spacing: CampfireTheme.Spacing.md) {
                            Text("Custom Duration")
                                .font(CampfireTheme.Typography.headline)
                                .foregroundColor(CampfireColors.mauve)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            HStack {
                                Picker("Minutes", selection: $customMinutes) {
                                    ForEach(1...120, id: \.self) { min in
                                        Text("\(min) min").tag(min)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .frame(height: 120)

                                MonumentButton("Start") {
                                    onSelect(customMinutes)
                                    dismiss()
                                }
                            }
                        }
                        .padding(CampfireTheme.Spacing.md)
                        .background(CampfireColors.surface)
                        .cornerRadius(CampfireTheme.CornerRadius.md)
                    }
                    .padding(CampfireTheme.Spacing.screenPadding)
                }
            }
            .navigationTitle("Set Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(CampfireColors.coral)
                }
            }
        }
    }
}

#Preview("Idle") {
    EmbersView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            return vm
        }())
}

#Preview("Running") {
    EmbersView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            vm.startTimer(durationSeconds: 1500) // 25 min
            return vm
        }())
}
