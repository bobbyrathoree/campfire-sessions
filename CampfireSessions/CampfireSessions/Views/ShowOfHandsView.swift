import SwiftUI

/// Voting/polls view with geometric styling
struct ShowOfHandsView: View {
    @EnvironmentObject var viewModel: FireViewModel

    @State private var showingCreatePoll = false

    var body: some View {
        ZStack {
            CampfireColors.cream.ignoresSafeArea()

            if viewModel.allPolls.isEmpty {
                emptyState
            } else {
                pollsList
            }

            // Floating add button
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        showingCreatePoll = true
                        HapticFeedback.light.trigger()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(CampfireColors.cream)
                            .frame(width: 52, height: 52)
                            .background(
                                Hexagon()
                                    .fill(CampfireColors.coral)
                                    .shadow(color: CampfireColors.coral.opacity(0.4), radius: 8, y: 4)
                            )
                    }
                    .padding(CampfireTheme.Spacing.screenPadding)
                }
            }
        }
        .sheet(isPresented: $showingCreatePoll) {
            CreatePollSheet()
        }
    }

    // MARK: - Subviews

    private var emptyState: some View {
        VStack(spacing: CampfireTheme.Spacing.md) {
            Image(systemName: "hand.raised")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(CampfireColors.dustyRose.opacity(0.5))

            Text("No polls yet")
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)

            Text("Create a poll to get quick feedback")
                .font(CampfireTheme.Typography.subheadline)
                .foregroundColor(CampfireColors.dustyRose)
        }
    }

    private var pollsList: some View {
        ScrollView {
            LazyVStack(spacing: CampfireTheme.Spacing.md) {
                // Active polls first
                if let currentPoll = viewModel.currentPoll {
                    Section {
                        PollCard(poll: currentPoll, isActive: true, members: viewModel.members)
                    } header: {
                        sectionHeader("Active Poll")
                    }
                }

                // Other active polls
                let otherActive = viewModel.allPolls.filter { !$0.isClosed && $0.id != viewModel.currentPoll?.id }
                if !otherActive.isEmpty {
                    ForEach(otherActive) { poll in
                        PollCard(poll: poll, isActive: true, members: viewModel.members)
                    }
                }

                // Closed polls
                let closed = viewModel.allPolls.filter { $0.isClosed }
                if !closed.isEmpty {
                    Section {
                        ForEach(closed) { poll in
                            PollCard(poll: poll, isActive: false, members: viewModel.members)
                        }
                    } header: {
                        sectionHeader("Past Polls")
                    }
                }
            }
            .padding(CampfireTheme.Spacing.screenPadding)
            .padding(.bottom, 80) // Space for FAB
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(CampfireTheme.Typography.caption)
            .foregroundColor(CampfireColors.dustyRose)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, CampfireTheme.Spacing.md)
    }
}

// MARK: - Poll Card

struct PollCard: View {
    let poll: Poll
    let isActive: Bool
    let members: [Member]

    @EnvironmentObject var viewModel: FireViewModel

    var hasVoted: Bool {
        viewModel.hasVoted(on: poll.id)
    }

    var myVote: Int? {
        guard let memberID = viewModel.localMemberID else { return nil }
        return poll.getVote(for: memberID)
    }

    var creatorName: String? {
        guard let creatorID = poll.createdBy else { return nil }
        return members.first { $0.id == creatorID }?.displayName
    }

    var body: some View {
        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.md) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: CampfireTheme.Spacing.xxs) {
                    Text(poll.question)
                        .font(CampfireTheme.Typography.headline)
                        .foregroundColor(CampfireColors.mauve)

                    // Creator info
                    if poll.isAnonymous {
                        HStack(spacing: 2) {
                            Image(systemName: "eye.slash")
                                .font(.system(size: 10))
                            Text("Anonymous poll")
                        }
                        .font(CampfireTheme.Typography.caption2)
                        .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
                    } else if let name = creatorName {
                        Text("by \(name)")
                            .font(CampfireTheme.Typography.caption2)
                            .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
                    }
                }

                Spacer()

                if !poll.isClosed {
                    Text("\(poll.totalVotes) vote\(poll.totalVotes == 1 ? "" : "s")")
                        .font(CampfireTheme.Typography.caption)
                        .foregroundColor(CampfireColors.dustyRose)
                }
            }

            // Anonymous voting indicator
            if poll.hasAnonymousVoting && !poll.isClosed {
                HStack(spacing: CampfireTheme.Spacing.xs) {
                    Image(systemName: "eye.slash")
                        .font(.system(size: 10))
                    Text("Votes are anonymous")
                }
                .font(CampfireTheme.Typography.caption2)
                .foregroundColor(CampfireColors.coral.opacity(0.8))
            }

            // Options
            let voteCounts = poll.voteCounts
            let maxVotes = voteCounts.max() ?? 0

            ForEach(Array(poll.options.enumerated()), id: \.offset) { index, option in
                PollOptionRow(
                    option: option,
                    votes: voteCounts[index],
                    totalVotes: poll.totalVotes,
                    isWinner: poll.isClosed && voteCounts[index] == maxVotes && maxVotes > 0,
                    isMyVote: myVote == index,
                    showResults: hasVoted || poll.isClosed,
                    isActive: isActive && !hasVoted
                ) {
                    viewModel.submitVote(pollID: poll.id, option: index)
                    SoundManager.shared.play(.voteSubmit)
                    HapticFeedback.success.trigger()
                }
            }

            // Footer
            HStack {
                Text(poll.createdAt.formatted(.relative(presentation: .named)))
                    .font(CampfireTheme.Typography.caption2)
                    .foregroundColor(CampfireColors.dustyRose)

                Spacer()

                if poll.isClosed {
                    Label("Closed", systemImage: "checkmark.circle")
                        .font(CampfireTheme.Typography.caption2)
                        .foregroundColor(CampfireColors.dustyRose)
                } else if poll.createdBy == viewModel.localMemberID {
                    Button {
                        viewModel.closePoll(poll.id)
                    } label: {
                        Text("Close Poll")
                            .font(CampfireTheme.Typography.caption)
                            .foregroundColor(CampfireColors.coral)
                    }
                }
            }
        }
        .padding(CampfireTheme.Spacing.md)
        .background(CampfireColors.surface)
        .cornerRadius(CampfireTheme.CornerRadius.card)
        .shadow(color: CampfireColors.shadow.opacity(0.06), radius: 4, y: 2)
        .opacity(poll.isClosed ? 0.8 : 1)
    }
}

// MARK: - Poll Option Row

struct PollOptionRow: View {
    let option: String
    let votes: Int
    let totalVotes: Int
    let isWinner: Bool
    let isMyVote: Bool
    let showResults: Bool
    let isActive: Bool
    let onVote: () -> Void

    var percentage: Double {
        guard totalVotes > 0 else { return 0 }
        return Double(votes) / Double(totalVotes)
    }

    var body: some View {
        Button(action: {
            if isActive {
                onVote()
            }
        }) {
            ZStack(alignment: .leading) {
                // Background progress bar (geometric)
                if showResults {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(isWinner ? CampfireColors.coral.opacity(0.2) : CampfireColors.stone.opacity(0.5))
                            .frame(width: geo.size.width * percentage)
                            .animation(CampfireTheme.Animation.standard, value: percentage)
                    }
                }

                // Option content
                HStack {
                    HStack(spacing: CampfireTheme.Spacing.sm) {
                        // Geometric vote indicator
                        if isMyVote {
                            ZStack {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(CampfireColors.coral)
                                    .frame(width: 20, height: 20)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(CampfireColors.cream)
                            }
                        } else if isActive {
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(CampfireColors.stone, lineWidth: 2)
                                .frame(width: 20, height: 20)
                        }

                        Text(option)
                            .font(CampfireTheme.Typography.body)
                            .foregroundColor(isWinner ? CampfireColors.coral : CampfireColors.mauve)
                    }

                    Spacer()

                    if showResults {
                        Text("\(Int(percentage * 100))%")
                            .font(CampfireTheme.Typography.caption)
                            .foregroundColor(CampfireColors.dustyRose)
                    }
                }
                .padding(CampfireTheme.Spacing.sm)
            }
            .frame(minHeight: 44)
            .background(CampfireColors.cream)
            .cornerRadius(CampfireTheme.CornerRadius.sm)
            .overlay(
                RoundedRectangle(cornerRadius: CampfireTheme.CornerRadius.sm)
                    .stroke(isActive ? CampfireColors.stone : Color.clear, lineWidth: 1)
            )
        }
        .disabled(!isActive)
    }
}

// MARK: - Create Poll Sheet

struct CreatePollSheet: View {
    @EnvironmentObject var viewModel: FireViewModel
    @Environment(\.dismiss) var dismiss

    @State private var question = ""
    @State private var options: [String] = ["", ""]
    @State private var isAnonymous = false
    @State private var hasAnonymousVoting = false

    var isValid: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        options.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.count >= 2
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: CampfireTheme.Spacing.xl) {
                        // Question
                        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
                            Text("Question")
                                .font(CampfireTheme.Typography.headline)
                                .foregroundColor(CampfireColors.mauve)

                            TextField("What should we decide?", text: $question)
                                .textFieldStyle(.plain)
                                .font(CampfireTheme.Typography.body)
                                .foregroundColor(CampfireColors.mauve)
                                .padding(CampfireTheme.Spacing.md)
                                .background(CampfireColors.surface)
                                .cornerRadius(CampfireTheme.CornerRadius.md)
                        }

                        // Options
                        VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
                            Text("Options")
                                .font(CampfireTheme.Typography.headline)
                                .foregroundColor(CampfireColors.mauve)

                            ForEach(options.indices, id: \.self) { index in
                                HStack {
                                    TextField("Option \(index + 1)", text: $options[index])
                                        .textFieldStyle(.plain)
                                        .font(CampfireTheme.Typography.body)
                                        .foregroundColor(CampfireColors.mauve)
                                        .padding(CampfireTheme.Spacing.md)
                                        .background(CampfireColors.surface)
                                        .cornerRadius(CampfireTheme.CornerRadius.md)

                                    if options.count > 2 {
                                        Button {
                                            options.remove(at: index)
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(CampfireColors.dustyRose)
                                        }
                                    }
                                }
                            }

                            if options.count < 5 {
                                Button {
                                    options.append("")
                                } label: {
                                    HStack {
                                        Image(systemName: "plus.circle")
                                        Text("Add Option")
                                    }
                                    .font(CampfireTheme.Typography.subheadline)
                                    .foregroundColor(CampfireColors.coral)
                                }
                            }
                        }

                        // Anonymous options
                        if viewModel.anonymousSettings.allowAnonymousPolls {
                            VStack(spacing: CampfireTheme.Spacing.md) {
                                Toggle(isOn: $isAnonymous) {
                                    HStack(spacing: CampfireTheme.Spacing.sm) {
                                        Image(systemName: "eye.slash")
                                            .font(.system(size: 14))
                                        Text("Anonymous poll")
                                    }
                                    .font(CampfireTheme.Typography.headline)
                                    .foregroundColor(CampfireColors.mauve)
                                }
                                .tint(CampfireColors.coral)

                                if viewModel.anonymousSettings.allowAnonymousVoting {
                                    Toggle(isOn: $hasAnonymousVoting) {
                                        HStack(spacing: CampfireTheme.Spacing.sm) {
                                            Image(systemName: "person.fill.questionmark")
                                                .font(.system(size: 14))
                                            Text("Anonymous voting")
                                        }
                                        .font(CampfireTheme.Typography.headline)
                                        .foregroundColor(CampfireColors.mauve)
                                    }
                                    .tint(CampfireColors.coral)
                                }
                            }
                        }

                        Spacer(minLength: CampfireTheme.Spacing.xxl)

                        // Create button
                        MonumentButton("Create Poll", icon: "hand.raised") {
                            createPoll()
                        }
                        .disabled(!isValid)
                        .opacity(isValid ? 1 : 0.5)
                    }
                    .padding(CampfireTheme.Spacing.screenPadding)
                }
            }
            .navigationTitle("New Poll")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(CampfireColors.coral)
                }
            }
            .onAppear {
                // Set defaults based on fire settings
                isAnonymous = viewModel.defaultAnonymous
                hasAnonymousVoting = viewModel.defaultAnonymous
            }
        }
    }

    private func createPoll() {
        let trimmedQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let validOptions = options
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !trimmedQuestion.isEmpty, validOptions.count >= 2 else { return }

        viewModel.createPoll(
            question: trimmedQuestion,
            options: validOptions,
            anonymous: isAnonymous,
            anonymousVoting: hasAnonymousVoting
        )
        SoundManager.shared.play(.tapSoft)
        dismiss()
    }
}

#Preview("Empty") {
    ShowOfHandsView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            return vm
        }())
}

#Preview("With Poll") {
    ShowOfHandsView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            vm.createPoll(question: "Which feature first?", options: ["Auth", "Dashboard", "Settings"])
            return vm
        }())
}
