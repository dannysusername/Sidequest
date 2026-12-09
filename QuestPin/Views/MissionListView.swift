import SwiftUI

/// All missions, grouped by state, with the player's totals on top.
struct MissionListView: View {
    let style: ThemeStyle
    let player: GeoPoint?
    let onSelect: (Mission) -> Void

    @Environment(MissionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    statsRow
                }

                Section("Open") {
                    if store.openMissions.isEmpty {
                        Text("No missions yet. Make one with + or roll a random one nearby.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(store.openMissions) { mission in
                        row(mission)
                            .swipeActions {
                                Button(role: .destructive) { store.delete(id: mission.id) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }

                if !store.finishedMissions.isEmpty {
                    Section {
                        ForEach(store.finishedMissions) { mission in
                            row(mission)
                                .swipeActions {
                                    Button(role: .destructive) { store.delete(id: mission.id) } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    Button { store.replay(id: mission.id) } label: {
                                        Label("Replay", systemImage: "arrow.counterclockwise")
                                    }
                                    .tint(style.controlTint)
                                }
                        }
                    } header: {
                        HStack {
                            Text("Finished")
                            Spacer()
                            Button("Clear") { confirmClear = true }
                                .font(.caption.bold())
                        }
                    }
                }
            }
            .navigationTitle("Missions")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Remove all finished missions?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Remove finished", role: .destructive) { store.clearFinished() }
            }
        }
        .tint(style.controlTint)
    }

    private var statsRow: some View {
        HStack {
            stat(style.id.rewardText(store.stats.totalReward), "Earned")
            Divider()
            stat("\(store.stats.completed)", "Passed")
            Divider()
            stat("\(store.stats.failed)", "Failed")
            Divider()
            stat("\(store.stats.bestStreak)", "Best streak")
        }
        .frame(maxWidth: .infinity)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func row(_ mission: Mission) -> some View {
        Button {
            onSelect(mission)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon(for: mission.status))
                    .font(.title3)
                    .foregroundStyle(color(for: mission.status))
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mission.title).font(.body.weight(.semibold)).foregroundStyle(.primary)
                    HStack(spacing: 8) {
                        Text(style.id.rewardText(mission.reward))
                        if let minutes = mission.timeLimitMinutes { Text("\(minutes) min") }
                        if let player { Text(distanceText(GeoMath.distance(player, mission.target))) }
                        if let sender = mission.sender { Text("from \(sender)") }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func icon(for status: MissionStatus) -> String {
        switch status {
        case .available: return "circle"
        case .active: return "play.circle.fill"
        case .completed: return "checkmark.seal.fill"
        case .failed: return "xmark.octagon.fill"
        }
    }

    private func color(for status: MissionStatus) -> Color {
        switch status {
        case .available: return .secondary
        case .active: return style.accent
        case .completed: return .green
        case .failed: return .red
        }
    }
}
