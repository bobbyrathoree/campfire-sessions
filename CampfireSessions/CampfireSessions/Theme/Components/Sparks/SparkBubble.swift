import SwiftUI

/// A floating bubble displaying an anonymous spark thought
/// Floats upward and fades as it ages
struct SparkBubble: View {
    let spark: Spark
    @State private var visualState: SparkVisualState
    @State private var animationTimer: Timer?

    init(spark: Spark) {
        self.spark = spark
        self._visualState = State(initialValue: SparkVisualState.create(for: spark))
    }

    var body: some View {
        Text(spark.text)
            .font(CampfireTheme.Typography.body)
            .foregroundColor(CampfireColors.mauve)
            .padding(.horizontal, CampfireTheme.Spacing.lg)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(
                Capsule()
                    .fill(CampfireColors.sparkColor)
                    .shadow(
                        color: CampfireColors.peach.opacity(0.3),
                        radius: 8,
                        y: 2
                    )
            )
            .scaleEffect(visualState.scale)
            .opacity(visualState.opacity)
            .offset(x: visualState.offsetX, y: visualState.offsetY)
            .onAppear {
                startAnimation()
            }
            .onDisappear {
                stopAnimation()
            }
    }

    private func startAnimation() {
        // Initial fade-in
        withAnimation(CampfireTheme.Animation.standard) {
            visualState.opacity = 1.0
            visualState.scale = 1.0
        }

        // Continuous floating animation
        animationTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            let progress = spark.lifetimeProgress()
            withAnimation(CampfireTheme.Animation.quick) {
                visualState.update(progress: progress)
            }
        }
    }

    private func stopAnimation() {
        animationTimer?.invalidate()
        animationTimer = nil
    }
}

// MARK: - Spark Input Bubble

/// Text input bubble for creating new sparks
struct SparkInputBubble: View {
    @Binding var text: String
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.sm) {
            TextField("Share a thought...", text: $text, axis: .vertical)
                .font(CampfireTheme.Typography.body)
                .foregroundColor(CampfireColors.mauve)
                .focused($isFocused)
                .lineLimit(3)
                .onChange(of: text) { _, newValue in
                    // Enforce character limit
                    if newValue.count > Spark.maxLength {
                        text = String(newValue.prefix(Spark.maxLength))
                    }
                }
                .submitLabel(.send)
                .onSubmit {
                    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        onSubmit()
                    }
                }

            if !text.isEmpty {
                Button(action: onSubmit) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 24))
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
        .animation(CampfireTheme.Animation.quick, value: text.isEmpty)
    }

    var characterCount: some View {
        Text("\(text.count)/\(Spark.maxLength)")
            .font(CampfireTheme.Typography.caption2)
            .foregroundColor(
                text.count > Spark.maxLength - 20
                    ? CampfireColors.coral
                    : CampfireColors.dustyRose
            )
    }
}

// MARK: - Anonymous Notice

/// Subtle notice that sparks are anonymous
struct AnonymousNotice: View {
    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.xs) {
            Image(systemName: "eye.slash")
                .font(.system(size: 12))

            Text("Sparks are always anonymous")
                .font(CampfireTheme.Typography.caption)
        }
        .foregroundColor(CampfireColors.dustyRose)
    }
}

// MARK: - Floating Spark Layer

/// A collection of floating spark bubbles
struct FloatingSparksLayer: View {
    let sparks: [Spark]
    @State private var positions: [UUID: CGPoint] = [:]

    var body: some View {
        GeometryReader { geo in
            ForEach(sparks) { spark in
                SparkBubble(spark: spark)
                    .position(positionFor(spark, in: geo.size))
            }
        }
    }

    private func positionFor(_ spark: Spark, in size: CGSize) -> CGPoint {
        if let pos = positions[spark.id] {
            return pos
        }

        // Generate random horizontal position, start near bottom
        let x = CGFloat.random(in: size.width * 0.2 ... size.width * 0.8)
        let y = size.height * 0.7 + CGFloat.random(in: -20...20)

        DispatchQueue.main.async {
            positions[spark.id] = CGPoint(x: x, y: y)
        }

        return CGPoint(x: x, y: y)
    }
}

// MARK: - Previews

#Preview("Spark Bubble") {
    ZStack {
        CampfireColors.cream.ignoresSafeArea()

        VStack(spacing: 20) {
            SparkBubble(spark: Spark.create(text: "What if we tried a different approach?"))
            SparkBubble(spark: Spark.create(text: "🎯"))
            SparkBubble(spark: Spark.create(text: "This feels like the right direction"))
        }
    }
}

#Preview("Spark Input") {
    ZStack {
        CampfireColors.cream.ignoresSafeArea()

        VStack(spacing: 20) {
            SparkInputBubble(text: .constant(""), onSubmit: {})
            SparkInputBubble(text: .constant("Great idea!"), onSubmit: {})
        }
        .padding()
    }
}

#Preview("Anonymous Notice") {
    AnonymousNotice()
        .padding()
        .background(CampfireColors.cream)
}
