import SwiftUI

/// Shared task list view with geometric styling
struct LogbookView: View {
    @EnvironmentObject var viewModel: FireViewModel

    @State private var newItemText = ""
    @State private var isAnonymous = false
    @FocusState private var isInputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Add item input
            inputSection
                .padding(CampfireTheme.Spacing.screenPadding)

            // Items list
            if viewModel.logbookItems.isEmpty {
                emptyState
            } else {
                itemsList
            }
        }
        .background(CampfireColors.cream)
        .onAppear {
            // Set default anonymous based on fire settings
            isAnonymous = viewModel.defaultAnonymous
        }
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: CampfireTheme.Spacing.sm) {
            HStack(spacing: CampfireTheme.Spacing.sm) {
                TextField("Add a task...", text: $newItemText)
                    .textFieldStyle(.plain)
                    .font(CampfireTheme.Typography.body)
                    .foregroundColor(CampfireColors.mauve)
                    .padding(CampfireTheme.Spacing.md)
                    .background(CampfireColors.surface)
                    .cornerRadius(CampfireTheme.CornerRadius.md)
                    .focused($isInputFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        addItem()
                    }

                Button {
                    addItem()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(newItemText.isEmpty ? CampfireColors.dustyRose : CampfireColors.coral)
                }
                .disabled(newItemText.isEmpty)
            }

            // Anonymous toggle (if allowed)
            if viewModel.anonymousSettings.allowAnonymousLogbook {
                HStack {
                    Button {
                        isAnonymous.toggle()
                        HapticFeedback.light.trigger()
                    } label: {
                        HStack(spacing: CampfireTheme.Spacing.xs) {
                            Image(systemName: isAnonymous ? "eye.slash.fill" : "eye")
                                .font(.system(size: 14))
                            Text(isAnonymous ? "Anonymous" : "Visible")
                                .font(CampfireTheme.Typography.caption)
                        }
                        .foregroundColor(isAnonymous ? CampfireColors.coral : CampfireColors.dustyRose)
                    }

                    Spacer()
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: CampfireTheme.Spacing.md) {
            Spacer()

            Image(systemName: "checklist")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(CampfireColors.dustyRose.opacity(0.5))

            Text("No tasks yet")
                .font(CampfireTheme.Typography.headline)
                .foregroundColor(CampfireColors.mauve)

            Text("Add something to track together")
                .font(CampfireTheme.Typography.subheadline)
                .foregroundColor(CampfireColors.dustyRose)

            Spacer()
        }
    }

    // MARK: - Items List

    private var itemsList: some View {
        ScrollView {
            LazyVStack(spacing: CampfireTheme.Spacing.md) {
                ForEach(viewModel.logbookItems) { item in
                    LogbookItemCard(
                        item: item,
                        members: viewModel.members,
                        onToggle: { checked in
                            viewModel.toggleLogbookItem(item.id, checked: checked)
                            if checked {
                                SoundManager.shared.play(.taskComplete)
                                HapticFeedback.success.trigger()
                            } else {
                                HapticFeedback.light.trigger()
                            }
                        },
                        onDelete: {
                            viewModel.removeLogbookItem(item.id)
                        }
                    )
                }
            }
            .padding(.horizontal, CampfireTheme.Spacing.screenPadding)
            .padding(.top, CampfireTheme.Spacing.sm)
            .padding(.bottom, CampfireTheme.Spacing.xl)
        }
    }

    // MARK: - Actions

    private func addItem() {
        let trimmed = newItemText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        viewModel.addLogbookItem(text: trimmed, anonymous: isAnonymous)
        newItemText = ""
        SoundManager.shared.play(.tapSoft)
    }
}

// MARK: - Item Card

struct LogbookItemCard: View {
    let item: LogbookItem
    let members: [Member]
    let onToggle: (Bool) -> Void
    let onDelete: () -> Void

    @State private var showingDetails = false

    var body: some View {
        HStack(spacing: CampfireTheme.Spacing.md) {
            // Geometric checkbox
            Button {
                onToggle(!item.isChecked)
            } label: {
                GeometricCheckbox(isChecked: item.isChecked)
            }

            // Content
            Button {
                showingDetails = true
            } label: {
                VStack(alignment: .leading, spacing: CampfireTheme.Spacing.xxs) {
                    Text(item.text)
                        .font(CampfireTheme.Typography.body)
                        .foregroundColor(item.isChecked ? CampfireColors.dustyRose : CampfireColors.mauve)
                        .strikethrough(item.isChecked, color: CampfireColors.dustyRose)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: CampfireTheme.Spacing.xs) {
                        // Creator info
                        if item.isAnonymous {
                            HStack(spacing: 2) {
                                Image(systemName: "eye.slash")
                                    .font(.system(size: 10))
                                Text("Anonymous")
                            }
                            .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
                        } else if let creatorID = item.createdBy,
                                  let creator = members.first(where: { $0.id == creatorID }) {
                            Text(creator.displayName)
                                .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
                        }

                        if item.isChecked, let checkedAt = item.checkedAt {
                            Text("• \(checkedAt.formatted(.relative(presentation: .named)))")
                                .foregroundColor(CampfireColors.dustyRose.opacity(0.7))
                        }
                    }
                    .font(CampfireTheme.Typography.caption2)
                }
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding(CampfireTheme.Spacing.md)
        .background(CampfireColors.surface)
        .cornerRadius(CampfireTheme.CornerRadius.md)
        .shadow(color: CampfireColors.shadow.opacity(0.06), radius: 4, y: 2)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .sheet(isPresented: $showingDetails) {
            LogbookItemDetailSheet(item: item, members: members)
        }
    }
}

// MARK: - Geometric Checkbox

struct GeometricCheckbox: View {
    let isChecked: Bool

    var body: some View {
        ZStack {
            // Outer square
            RoundedRectangle(cornerRadius: 4)
                .stroke(isChecked ? CampfireColors.coral : CampfireColors.stone, lineWidth: 2)
                .frame(width: 24, height: 24)

            // Inner fill when checked
            if isChecked {
                RoundedRectangle(cornerRadius: 2)
                    .fill(CampfireColors.coral)
                    .frame(width: 14, height: 14)
            }
        }
    }
}

// MARK: - Item Detail Sheet

struct LogbookItemDetailSheet: View {
    let item: LogbookItem
    let members: [Member]
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                CampfireColors.cream.ignoresSafeArea()

                VStack(alignment: .leading, spacing: CampfireTheme.Spacing.xl) {
                    // Status
                    HStack(spacing: CampfireTheme.Spacing.sm) {
                        GeometricCheckbox(isChecked: item.isChecked)
                        Text(item.isChecked ? "Completed" : "Not completed")
                            .foregroundColor(item.isChecked ? CampfireColors.coral : CampfireColors.dustyRose)
                    }
                    .font(CampfireTheme.Typography.headline)

                    // Text
                    Text(item.text)
                        .font(CampfireTheme.Typography.body)
                        .foregroundColor(CampfireColors.mauve)

                    // Metadata
                    VStack(alignment: .leading, spacing: CampfireTheme.Spacing.sm) {
                        // Creator
                        if item.isAnonymous {
                            Label {
                                Text("Created anonymously")
                            } icon: {
                                Image(systemName: "eye.slash")
                            }
                        } else if let creatorID = item.createdBy,
                                  let creator = members.first(where: { $0.id == creatorID }) {
                            Label {
                                Text("Created by \(creator.displayName)")
                            } icon: {
                                Image(systemName: "person")
                            }
                        }

                        Label {
                            Text("Added \(item.createdAt.formatted(.relative(presentation: .named)))")
                        } icon: {
                            Image(systemName: "clock")
                        }

                        if item.isChecked, let checkedAt = item.checkedAt {
                            Label {
                                Text("Completed \(checkedAt.formatted(.relative(presentation: .named)))")
                            } icon: {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    .font(CampfireTheme.Typography.caption)
                    .foregroundColor(CampfireColors.dustyRose)

                    Spacer()
                }
                .padding(CampfireTheme.Spacing.screenPadding)
            }
            .navigationTitle("Task Details")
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

#Preview {
    LogbookView()
        .environmentObject({
            let vm = FireViewModel()
            vm.startFire(name: "Sprint Planning")
            vm.addLogbookItem(text: "Review PRs")
            vm.addLogbookItem(text: "Update docs")
            vm.addLogbookItem(text: "Deploy to staging")
            return vm
        }())
}
