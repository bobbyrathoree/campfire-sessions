import SwiftUI

/// Sparks tab - anonymous ephemeral thoughts that float upward
/// Sparks are ALWAYS anonymous and auto-expire after 2 minutes
struct SparksView: View {
    @ObservedObject var viewModel: FireViewModel

    @State private var sparkText: String = ""
    @State private var showingInput: Bool = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        ZStack {
            // Background
            CampfireColors.cream.ignoresSafeArea()

            // Floating sparks layer
            GeometryReader { geo in
                FloatingSparkField(
                    sparks: viewModel.activeSparks,
                    size: geo.size
                )
            }

            // Bottom input area
            VStack {
                Spacer()

                inputArea
                    .padding(.horizontal, CampfireTheme.Spacing.lg)
                    .padding(.bottom, CampfireTheme.Spacing.lg)
            }

            // Empty state
            if viewModel.activeSparks.isEmpty && !showingInput {
                emptyState
            }
        }
        .animation(CampfireTheme.Animation.standard, value: viewModel.activeSparks.count)
    }

    // MARK: - Input Area

    private var inputArea: some View {
        VStack(spacing: CampfireTheme.Spacing.sm) {
            if showingInput {
                // Anonymous notice
                AnonymousNotice()
                    .transition(.opacity.combined(with: .move(edge: .bottom)))

                // Input bubble
                HStack(spacing: CampfireTheme.Spacing.sm) {
                    TextField("Share a thought...", text: $sparkText, axis: .vertical)
                        .font(CampfireTheme.Typography.body)
                        .foregroundColor(CampfireColors.mauve)
                        .focused($inputFocused)
                        .lineLimit(3)
                        .onChange(of: sparkText) { _, newValue in
                            if newValue.count > Spark.maxLength {
                                sparkText = String(newValue.prefix(Spark.maxLength))
                            }
                        }
                        .submitLabel(.send)
                        .onSubmit(submitSpark)

                    if !sparkText.isEmpty {
                        Button(action: submitSpark) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(CampfireColors.coral)
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, CampfireTheme.Spacing.lg)
                .padding(.vertical, CampfireTheme.Spacing.md)
                .background(
                    Capsule()
                        .fill(CampfireColors.sparkColor)
                        .shadow(
                            color: CampfireColors.shadow.opacity(0.1),
                            radius: 8,
                            y: 4
                        )
                )

                // Character count
                if !sparkText.isEmpty {
                    HStack {
                        Spacer()
                        Text("\(sparkText.count)/\(Spark.maxLength)")
                            .font(CampfireTheme.Typography.caption2)
                            .foregroundColor(
                                sparkText.count > Spark.maxLength - 20
                                    ? CampfireColors.coral
                                    : CampfireColors.dustyRose
                            )
                    }
                    .padding(.horizontal, CampfireTheme.Spacing.sm)
                }
            } else {
                // Add spark button
                Button(action: {
                    withAnimation(CampfireTheme.Animation.standard) {
                        showingInput = true
                        inputFocused = true
                    }
                }) {
                    HStack(spacing: CampfireTheme.Spacing.sm) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 16, weight: .medium))
                        Text("Share a spark")
                            .font(CampfireTheme.Typography.headline)
                    }
                    .foregroundColor(CampfireColors.cream)
                    .padding(.horizontal, CampfireTheme.Spacing.xl)
                    .padding(.vertical, CampfireTheme.Spacing.md)
                    .background(
                        Capsule()
                            .fill(CampfireColors.coral)
                            .shadow(
                                color: CampfireColors.coral.opacity(0.3),
                                radius: 8,
                                y: 4
                            )
                    )
                }
            }
        }
        .animation(CampfireTheme.Animation.quick, value: sparkText.isEmpty)
        .animation(CampfireTheme.Animation.standard, value: showingInput)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: CampfireTheme.Spacing.lg) {
            Image(systemName: "sparkles")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(CampfireColors.dustyRose.opacity(0.5))

            VStack(spacing: CampfireTheme.Spacing.xs) {
                Text("No sparks yet")
                    .font(CampfireTheme.Typography.title3)
                    .foregroundColor(CampfireColors.mauve)

                Text("Share anonymous thoughts that float away")
                    .font(CampfireTheme.Typography.subheadline)
                    .foregroundColor(CampfireColors.dustyRose)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(CampfireTheme.Spacing.xxl)
    }

    // MARK: - Actions

    private func submitSpark() {
        let text = sparkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        viewModel.addSpark(text: text)

        withAnimation(CampfireTheme.Animation.quick) {
            sparkText = ""
            showingInput = false
            inputFocused = false
        }
    }
}

// MARK: - Floating Spark Field

/// Animated field of floating spark bubbles
struct FloatingSparkField: View {
    let sparks: [Spark]
    let size: CGSize

    @State private var sparkPositions: [UUID: SparkPosition] = [:]
    @State private var updateTimer: Timer?

    var body: some View {
        ForEach(sparks) { spark in
            SparkBubbleView(spark: spark)
                .position(
                    x: position(for: spark).x,
                    y: position(for: spark).y
                )
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.5).combined(with: .opacity),
                    removal: .opacity
                ))
        }
        .onAppear { startUpdateTimer() }
        .onDisappear { stopUpdateTimer() }
    }

    private func position(for spark: Spark) -> CGPoint {
        if let pos = sparkPositions[spark.id] {
            // Animate upward and drift
            let progress = spark.lifetimeProgress()
            let yOffset = progress * size.height * 0.6
            let xDrift = sin(progress * .pi * 4) * 20

            return CGPoint(
                x: pos.baseX + xDrift,
                y: pos.baseY - yOffset
            )
        }

        // Generate initial position
        let x = CGFloat.random(in: size.width * 0.15 ... size.width * 0.85)
        let y = size.height * 0.7 + CGFloat.random(in: -30...30)

        DispatchQueue.main.async {
            sparkPositions[spark.id] = SparkPosition(baseX: x, baseY: y)
        }

        return CGPoint(x: x, y: y)
    }

    private func startUpdateTimer() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            // Trigger view updates for animation
        }
    }

    private func stopUpdateTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }
}

struct SparkPosition {
    let baseX: CGFloat
    let baseY: CGFloat
}

// MARK: - Spark Bubble View

/// Individual spark bubble with lifecycle animation
struct SparkBubbleView: View {
    let spark: Spark

    @State private var appeared = false

    var body: some View {
        let progress = spark.lifetimeProgress()

        Text(spark.text)
            .font(CampfireTheme.Typography.body)
            .foregroundColor(CampfireColors.mauve)
            .padding(.horizontal, CampfireTheme.Spacing.lg)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(
                Capsule()
                    .fill(CampfireColors.sparkColor)
                    .shadow(
                        color: CampfireColors.peach.opacity(0.3 * opacity(for: progress)),
                        radius: 8,
                        y: 2
                    )
            )
            .scaleEffect(scale(for: progress))
            .opacity(opacity(for: progress))
            .onAppear {
                withAnimation(CampfireTheme.Animation.standard) {
                    appeared = true
                }
            }
    }

    private func scale(for progress: Double) -> CGFloat {
        if progress < 0.1 {
            return 0.8 + CGFloat(progress * 2) // Grow in
        } else if progress > 0.85 {
            return 1.0 - CGFloat((progress - 0.85) * 1.5) // Shrink out
        }
        return 1.0
    }

    private func opacity(for progress: Double) -> Double {
        if progress < 0.1 {
            return progress * 10 // Fade in
        } else if progress > 0.7 {
            return (1.0 - progress) / 0.3 // Fade out
        }
        return 1.0
    }
}

// MARK: - Previews

#Preview("Sparks View - Empty") {
    let vm = FireViewModel()
    return SparksView(viewModel: vm)
}

#Preview("Sparks View - With Sparks") {
    let vm = FireViewModel()
    // Note: In preview, we can't easily add sparks without starting a fire
    // This preview shows the empty state
    return SparksView(viewModel: vm)
}
