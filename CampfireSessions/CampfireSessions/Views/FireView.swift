import SwiftUI

/// Main workspace view when inside a Fire
/// Features central monument with floating sparks and minimal tab navigation
struct FireView: View {
    @EnvironmentObject var viewModel: FireViewModel

    var body: some View {
        ZStack {
            // Background gradient
            CampfireColors.skyGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Compact header with TTL
                FireHeader()

                // Tab content
                TabView(selection: $viewModel.selectedTab) {
                    LogbookView()
                        .tag(FireTab.logbook)

                    EmbersView()
                        .tag(FireTab.embers)

                    SparksView(viewModel: viewModel)
                        .tag(FireTab.sparks)

                    ShowOfHandsView()
                        .tag(FireTab.showOfHands)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Custom geometric tab bar
                FireTabBar(selectedTab: $viewModel.selectedTab)
            }
        }
        .sheet(isPresented: $viewModel.showingMemberSheet) {
            MemberListSheet()
        }
        .sheet(isPresented: $viewModel.showingSettingsSheet) {
            FireSettingsSheet()
        }
    }
}

// MARK: - Fire Header

struct FireHeader: View {
    @EnvironmentObject var viewModel: FireViewModel

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.md) {
            // Space name (tap for settings)
            Button {
                viewModel.showingSettingsSheet = true
            } label: {
                HStack(spacing: CampfireTheme.Spacing.sm) {
                    CompactMonument(ttlProgress: viewModel.lifetimeProgress)
                        .frame(width: 36, height: 36)

                    Text(viewModel.fireName)
                        .font(CampfireTheme.Typography.headline)
                        .foregroundColor(CampfireColors.mauve)
                }
            }

            Spacer()

            // TTL Indicator
            CompactTTLIndicator(
                progress: viewModel.lifetimeProgress,
                size: 28
            )

            // Member count badge (tap for list)
            Button {
                viewModel.showingMemberSheet = true
            } label: {
                MemberCountBadge(count: viewModel.memberCount)
            }

            // Sound toggle
            SoundToggle()
        }
        .padding(.horizontal, CampfireTheme.Spacing.screenPadding)
        .padding(.vertical, CampfireTheme.Spacing.sm)
        .background(
            CampfireColors.cream.opacity(0.95)
                .shadow(color: CampfireColors.shadow.opacity(0.08), radius: 4, y: 2)
        )
    }
}

// MARK: - Custom Tab Bar

struct FireTabBar: View {
    @Binding var selectedTab: FireTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(FireTab.allCases) { tab in
                TabBarButton(
                    tab: tab,
                    isSelected: selectedTab == tab
                ) {
                    withAnimation(CampfireTheme.Animation.quick) {
                        selectedTab = tab
                    }
                    HapticFeedback.light.trigger()
                    SoundManager.shared.play(.tapSoft)
                }
            }
        }
        .padding(.vertical, CampfireTheme.Spacing.sm)
        .padding(.bottom, CampfireTheme.Spacing.xs)
        .background(
            CampfireColors.cream
                .shadow(color: CampfireColors.shadow.opacity(0.1), radius: 8, y: -4)
        )
    }
}

struct TabBarButton: View {
    let tab: FireTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: CampfireTheme.Spacing.xxs) {
                // Geometric icon container
                ZStack {
                    if isSelected {
                        Hexagon()
                            .fill(CampfireColors.coral.opacity(0.15))
                            .frame(width: 36, height: 36)
                    }

                    Image(systemName: tab.icon)
                        .font(.system(size: 18, weight: isSelected ? .medium : .regular))
                }
                .frame(height: 36)

                Text(tab.title)
                    .font(CampfireTheme.Typography.caption2)
            }
            .foregroundColor(isSelected ? CampfireColors.coral : CampfireColors.dustyRose)
            .frame(maxWidth: .infinity)
            .padding(.vertical, CampfireTheme.Spacing.xs)
        }
    }
}

// MARK: - Member List Sheet

struct MemberListSheet: View {
    @EnvironmentObject var viewModel: FireViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.members) { member in
                            MemberRow(
                                member: member,
                                isCurrentUser: member.id == viewModel.localMemberID
                            )
                            .padding(.horizontal, CampfireTheme.Spacing.screenPadding)
                            .padding(.vertical, CampfireTheme.Spacing.md)

                            Divider()
                                .foregroundColor(CampfireColors.stone)
                        }
                    }
                }
            }
            .navigationTitle("Gathered")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(CampfireColors.coral)
                }
            }
        }
    }
}

// MARK: - Fire Settings Sheet

struct FireSettingsSheet: View {
    @EnvironmentObject var viewModel: FireViewModel
    @Environment(\.dismiss) var dismiss

    @State private var showingLeaveConfirmation = false

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: CampfireTheme.Spacing.xl) {
                        // Monument visual with info
                        spaceInfoSection
                            .padding(.top, CampfireTheme.Spacing.xl)

                        // Time remaining with hexagonal ring
                        timeSection

                        // Extend time button
                        MonumentButton("Extend (+30 min)", icon: "plus") {
                            viewModel.addWood(additionalMinutes: 30)
                            SoundManager.shared.play(.taskComplete)
                        }

                        // Anonymous mode indicator
                        if viewModel.defaultAnonymous {
                            HStack(spacing: CampfireTheme.Spacing.sm) {
                                Image(systemName: "eye.slash")
                                Text("Anonymous mode enabled")
                            }
                            .font(CampfireTheme.Typography.caption)
                            .foregroundColor(CampfireColors.dustyRose)
                            .padding()
                            .background(CampfireColors.surface)
                            .cornerRadius(CampfireTheme.CornerRadius.md)
                        }

                        Spacer(minLength: CampfireTheme.Spacing.xxl)

                        // Leave Space
                        Button {
                            showingLeaveConfirmation = true
                        } label: {
                            HStack(spacing: CampfireTheme.Spacing.sm) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("Leave Space")
                            }
                            .font(CampfireTheme.Typography.headline)
                            .foregroundColor(CampfireColors.error)
                        }
                    }
                    .padding(CampfireTheme.Spacing.screenPadding)
                }
            }
            .navigationTitle("Space Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundColor(CampfireColors.coral)
                }
            }
            .confirmationDialog(
                "Leave Space?",
                isPresented: $showingLeaveConfirmation,
                titleVisibility: .visible
            ) {
                Button("Leave Space", role: .destructive) {
                    viewModel.leaveFire()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You can rejoin if the space is still active.")
            }
        }
    }

    private var spaceInfoSection: some View {
        VStack(spacing: CampfireTheme.Spacing.lg) {
            // Monument visual
            MonumentView(
                activityLevel: viewModel.activityLevel,
                ttlProgress: viewModel.lifetimeProgress,
                memberCount: viewModel.memberCount
            )
            .frame(width: 150, height: 150)

            Text(viewModel.fireName)
                .font(CampfireTheme.Typography.title)
                .foregroundColor(CampfireColors.mauve)

            Text("\(viewModel.memberCount) gathered")
                .font(CampfireTheme.Typography.subheadline)
                .foregroundColor(CampfireColors.dustyRose)
        }
    }

    private var timeSection: some View {
        VStack(spacing: CampfireTheme.Spacing.md) {
            TimerDisplayRing(
                progress: viewModel.lifetimeProgress,
                remainingTime: TimeInterval(viewModel.remainingSeconds),
                size: 140
            )

            Text("Time Remaining")
                .font(CampfireTheme.Typography.caption)
                .foregroundColor(CampfireColors.dustyRose)
        }
    }
}

// MARK: - Supporting Views

/// TTL Display for header (compact version)
struct TTLDisplay: View {
    let totalSeconds: Int
    let remainingSeconds: Int

    var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var body: some View {
        CompactTTLIndicator(progress: progress, size: 28)
    }
}

/// TTL Ring (legacy - now uses TTLDecayRing internally)
struct TTLRing: View {
    let progress: Double
    let remainingText: String
    let size: CGFloat

    var body: some View {
        ZStack {
            TTLDecayRing(progress: progress, lineWidth: 4, size: size)

            Text(remainingText)
                .font(CampfireTheme.Typography.caption2)
                .foregroundColor(CampfireColors.mauve)
        }
    }
}

/// Member count badge
struct MemberCountBadge: View {
    let count: Int

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.xxs) {
            Image(systemName: "person.2.fill")
                .font(.system(size: 12))
            Text("\(count)")
                .font(CampfireTheme.Typography.badge)
        }
        .foregroundColor(CampfireColors.cream)
        .padding(.horizontal, CampfireTheme.Spacing.sm)
        .padding(.vertical, CampfireTheme.Spacing.xs)
        .background(
            Capsule()
                .fill(CampfireColors.dustyRose)
        )
    }
}

/// Member row in list
struct MemberRow: View {
    let member: Member
    let isCurrentUser: Bool

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.md) {
            MemberAvatar(displayName: member.displayName, size: 40)

            VStack(alignment: .leading, spacing: CampfireTheme.Spacing.xxs) {
                Text(member.displayName)
                    .font(CampfireTheme.Typography.headline)
                    .foregroundColor(CampfireColors.mauve)

                if isCurrentUser {
                    Text("You")
                        .font(CampfireTheme.Typography.caption)
                        .foregroundColor(CampfireColors.dustyRose)
                }
            }

            Spacer()
        }
    }
}

/// Member avatar circle
struct MemberAvatar: View {
    let displayName: String
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            Circle()
                .fill(avatarColor)

            Text(initials)
                .font(.system(size: size * 0.4, weight: .medium))
                .foregroundColor(CampfireColors.cream)
        }
        .frame(width: size, height: size)
    }

    private var initials: String {
        let components = displayName.split(separator: " ")
        if components.count >= 2 {
            return String(components[0].prefix(1)) + String(components[1].prefix(1))
        }
        return String(displayName.prefix(2)).uppercased()
    }

    private var avatarColor: Color {
        let colors = [CampfireColors.coral, CampfireColors.dustyRose, CampfireColors.peach, CampfireColors.softSky]
        let hash = displayName.hash
        return colors[abs(hash) % colors.count]
    }
}

#Preview {
    FireView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            return vm
        }())
}
