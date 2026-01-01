import SwiftUI

struct HomeView: View {
    @EnvironmentObject var viewModel: FireViewModel

    @State private var showingCreateSheet = false
    @State private var displayName = ""
    @State private var monumentFloat: CGFloat = 0

    var body: some View {
        NavigationStack {
            ZStack {
                // Sunset sky gradient background
                CampfireColors.skyGradient
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer()

                    // Monument silhouette
                    monumentSection
                        .offset(y: monumentFloat)

                    Spacer()

                    // Identity input
                    identitySection
                        .padding(.horizontal, CampfireTheme.Spacing.screenPadding)

                    // Begin button
                    MonumentButton("Begin", icon: "arrow.right") {
                        viewModel.localDisplayName = displayName.isEmpty ? "Anonymous" : displayName
                        showingCreateSheet = true
                    }
                    .padding(.top, CampfireTheme.Spacing.xl)

                    // Nearby spaces section
                    nearbySection
                        .padding(.top, CampfireTheme.Spacing.xxl)
                        .padding(.horizontal, CampfireTheme.Spacing.screenPadding)

                    Spacer()
                        .frame(height: CampfireTheme.Spacing.xxxl)
                }

                // Sound toggle in corner
                VStack {
                    HStack {
                        Spacer()
                        SoundToggle()
                            .padding(CampfireTheme.Spacing.md)
                    }
                    Spacer()
                }
            }
            .sheet(isPresented: $showingCreateSheet) {
                CreateFireSheet()
            }
            .onAppear {
                startFloatAnimation()
                SoundManager.shared.startAmbient()
            }
        }
    }

    // MARK: - Monument Section

    private var monumentSection: some View {
        VStack(spacing: CampfireTheme.Spacing.xl) {
            // Monument visual
            ZStack {
                // Glow aura
                Circle()
                    .fill(CampfireColors.monumentGlowGradient)
                    .frame(width: 200, height: 200)
                    .blur(radius: 20)

                // Monument silhouette
                MonumentSilhouette(color: CampfireColors.coral)
                    .frame(width: 100, height: 140)
            }

            // Title and tagline
            VStack(spacing: CampfireTheme.Spacing.sm) {
                Text("Gather")
                    .font(CampfireTheme.Typography.largeTitle)
                    .foregroundColor(CampfireColors.mauve)

                Text("Create a space. Collaborate in silence.")
                    .font(CampfireTheme.Typography.subheadline)
                    .foregroundColor(CampfireColors.dustyRose)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Identity Section

    private var identitySection: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
            Text("Your name")
                .font(CampfireTheme.Typography.caption)
                .foregroundColor(CampfireColors.dustyRose)

            TextField("Anonymous", text: $displayName)
                .textFieldStyle(.plain)
                .font(CampfireTheme.Typography.body)
                .foregroundColor(CampfireColors.mauve)
                .padding()
                .background(CampfireColors.surface)
                .cornerRadius(CampfireTheme.CornerRadius.md)
                .shadow(color: CampfireColors.shadow.opacity(0.08), radius: 4, y: 2)
        }
    }

    // MARK: - Nearby Section

    private var nearbySection: some View {
        VStack(spacing: CampfireTheme.Spacing.md) {
            HStack {
                Text("Nearby Spaces")
                    .font(CampfireTheme.Typography.headline)
                    .foregroundColor(CampfireColors.mauve)
                Spacer()
            }

            // Empty state
            VStack(spacing: CampfireTheme.Spacing.sm) {
                Image(systemName: "sparkles")
                    .font(.system(size: 28, weight: .light))
                    .foregroundColor(CampfireColors.dustyRose.opacity(0.6))

                Text("No spaces nearby")
                    .font(CampfireTheme.Typography.subheadline)
                    .foregroundColor(CampfireColors.dustyRose)

                Text("Begin to create one")
                    .font(CampfireTheme.Typography.caption)
                    .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, CampfireTheme.Spacing.xl)
            .background(CampfireColors.surface.opacity(0.6))
            .cornerRadius(CampfireTheme.CornerRadius.card)
        }
    }

    // MARK: - Animation

    private func startFloatAnimation() {
        withAnimation(CampfireTheme.Animation.float) {
            monumentFloat = -8
        }
    }
}

// MARK: - Monument Button

/// Primary action button with geometric styling
struct MonumentButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    init(_ title: String, icon: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: {
            HapticFeedback.light.trigger()
            SoundManager.shared.play(.buttonPress)
            action()
        }) {
            HStack(spacing: CampfireTheme.Spacing.sm) {
                Text(title)
                    .font(CampfireTheme.Typography.headline)

                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .foregroundColor(CampfireColors.cream)
            .padding(.horizontal, CampfireTheme.Spacing.xl)
            .padding(.vertical, CampfireTheme.Spacing.md)
            .background(
                Capsule()
                    .fill(CampfireColors.coral)
                    .shadow(
                        color: CampfireColors.coral.opacity(0.4),
                        radius: 12,
                        y: 6
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Create Fire Sheet

struct CreateFireSheet: View {
    @EnvironmentObject var viewModel: FireViewModel
    @Environment(\.dismiss) var dismiss

    @State private var spaceName = ""
    @State private var ttlMinutes = 120
    @State private var usePassphrase = false
    @State private var passphrase = ""
    @State private var anonymousMode: AnonymousMode = .standard

    let ttlOptions = [30, 60, 120, 180, 240]

    enum AnonymousMode: String, CaseIterable {
        case standard = "Standard"
        case anonymous = "Anonymous"
        case transparent = "Transparent"

        var settings: AnonymousSettings {
            switch self {
            case .standard: return .standard
            case .anonymous: return .fullyAnonymous
            case .transparent: return .transparent
            }
        }

        var description: String {
            switch self {
            case .standard: return "Names visible, anonymous optional"
            case .anonymous: return "Everything anonymous by default"
            case .transparent: return "All identities visible"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: CampfireTheme.Spacing.xl) {
                        // Space name
                        inputSection

                        // Duration
                        durationSection

                        // Anonymous mode
                        anonymousSection

                        // Passphrase toggle
                        passphraseSection

                        Spacer(minLength: CampfireTheme.Spacing.xxl)

                        // Create button
                        MonumentButton("Create Space", icon: "arrow.right") {
                            createSpace()
                        }
                        .disabled(spaceName.isEmpty)
                        .opacity(spaceName.isEmpty ? 0.5 : 1)
                    }
                    .padding(CampfireTheme.Spacing.screenPadding)
                }
            }
            .navigationTitle("New Space")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(CampfireColors.coral)
                }
            }
        }
    }

    // MARK: - Sections

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
            Text("Space Name")
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)

            TextField("Sprint Planning", text: $spaceName)
                .textFieldStyle(.plain)
                .font(CampfireTheme.Typography.body)
                .foregroundColor(CampfireColors.mauve)
                .padding()
                .background(CampfireColors.surface)
                .cornerRadius(CampfireTheme.CornerRadius.md)
        }
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
            Text("Duration")
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)

            Picker("Duration", selection: $ttlMinutes) {
                ForEach(ttlOptions, id: \.self) { minutes in
                    Text(formatDuration(minutes)).tag(minutes)
                }
            }
            .pickerStyle(.segmented)
            .tint(CampfireColors.coral)
        }
    }

    private var anonymousSection: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
            Text("Identity Mode")
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)

            Picker("Mode", selection: $anonymousMode) {
                ForEach(AnonymousMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .tint(CampfireColors.coral)

            Text(anonymousMode.description)
                .font(CampfireTheme.Typography.caption)
                .foregroundColor(CampfireColors.dustyRose)
        }
    }

    private var passphraseSection: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
            Toggle(isOn: $usePassphrase) {
                HStack(spacing: CampfireTheme.Spacing.sm) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14))
                    Text("Require passphrase")
                }
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)
            }
            .tint(CampfireColors.coral)

            if usePassphrase {
                TextField("Enter passphrase", text: $passphrase)
                    .textFieldStyle(.plain)
                    .font(CampfireTheme.Typography.body)
                    .foregroundColor(CampfireColors.mauve)
                    .padding()
                    .background(CampfireColors.surface)
                    .cornerRadius(CampfireTheme.CornerRadius.md)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(CampfireTheme.Animation.quick, value: usePassphrase)
    }

    // MARK: - Helpers

    private func formatDuration(_ minutes: Int) -> String {
        if minutes >= 60 {
            return "\(minutes / 60)h"
        }
        return "\(minutes)m"
    }

    private func createSpace() {
        viewModel.startFire(
            name: spaceName,
            ttlSeconds: ttlMinutes * 60,
            isProtected: usePassphrase && !passphrase.isEmpty,
            anonymousSettings: anonymousMode.settings
        )
        SoundManager.shared.play(.memberJoin)
        dismiss()
    }
}

// MARK: - Legacy FireButton (alias for MonumentButton)

typealias FireButton = MonumentButton

#Preview {
    HomeView()
        .environmentObject(FireViewModel())
}
