import SwiftUI
import UIKit

/// Shows a mission someone sent, so the player can accept or turn it down.
struct IncomingMissionView: View {
    let mission: Mission
    let style: ThemeStyle
    let player: GeoPoint?
    let onAccept: (_ startNow: Bool) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(style.text(mission.sender.map { "Incoming from \($0)" } ?? "Incoming mission"))
                .font(style.font(13, .heavy))
                .foregroundStyle(style.secondary)
            Text(style.text(mission.title))
                .font(style.font(30, .black))
            DifficultyPips(difficulty: mission.difficulty, style: style)
            if !mission.objective.isEmpty {
                Text(mission.objective).font(style.font(16, .medium))
            }
            HStack(spacing: 14) {
                Label(style.id.rewardText(mission.reward), systemImage: "trophy.fill").foregroundStyle(style.accent)
                if let minutes = mission.timeLimitMinutes { Label("\(minutes) min", systemImage: "timer") }
                if let player { Label(distanceText(GeoMath.distance(player, mission.target)), systemImage: "location.fill") }
            }
            .font(style.font(14, .bold))
            if let place = mission.placeName {
                Label(place, systemImage: "mappin.and.ellipse").font(style.font(13, .medium)).opacity(0.8)
            }
            Spacer(minLength: 8)
            Button {
                onAccept(true)
                dismiss()
            } label: {
                Text(style.text("Accept and start"))
                    .font(style.font(18, .black))
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(style.panel)
                    .background(style.accent, in: RoundedRectangle(cornerRadius: style.corner))
            }
            Button {
                onAccept(false)
                dismiss()
            } label: {
                Text(style.text("Save for later"))
                    .font(style.font(16, .bold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            Button("Decline", role: .cancel) { dismiss() }
                .frame(maxWidth: .infinity)
                .font(style.font(14, .medium))
        }
        .buttonStyle(.plain)
        .padding(24)
        .foregroundStyle(style.panelText)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(style.panel.opacity(1).ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}

/// Paste a mission message or link that came in some way other than tapping it.
struct ImportMissionView: View {
    let style: ThemeStyle
    let onFound: (Mission) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Paste the mission message or link", text: $text, axis: .vertical)
                        .lineLimit(3...8)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        if let pasted = UIPasteboard.general.string { text = pasted }
                    } label: {
                        Label("Paste from clipboard", systemImage: "doc.on.clipboard")
                    }
                } footer: {
                    Text("When someone sends you a mission, tapping its questpin:// link opens it here. If the link isn't tappable, copy the whole message and paste it above.")
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
            }
            .navigationTitle("Add a Mission")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Open") { open() }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .tint(style.controlTint)
    }

    private func open() {
        do {
            let mission = try MissionCodec.decode(text: text)
            dismiss()
            onFound(mission)
        } catch {
            self.error = "That doesn't look like a QuestPin mission. Copy the whole message, including the questpin:// link."
        }
    }
}

/// Name, travel mode and stats reset.
struct ProfileView: View {
    let style: ThemeStyle
    @Binding var playerName: String
    @Binding var travel: MapServices.Travel
    let onImport: () -> Void

    @Environment(MissionStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Your name", text: $playerName)
                        .textContentType(.givenName)
                } header: {
                    Text("Player")
                } footer: {
                    Text("Your name shows on missions you send, like \"New mission from \(playerName.isEmpty ? "you" : playerName)\".")
                }
                Section("Directions") {
                    Picker("Route for", selection: $travel) {
                        ForEach(MapServices.Travel.allCases) { mode in
                            Label(mode.label, systemImage: mode.symbol).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Missions") {
                    Button {
                        dismiss()
                        onImport()
                    } label: {
                        Label("Paste a mission someone sent", systemImage: "tray.and.arrow.down")
                    }
                }
                Section("Stats") {
                    LabeledContent("Earned", value: style.id.rewardText(store.stats.totalReward))
                    LabeledContent("Missions passed", value: "\(store.stats.completed)")
                    LabeledContent("Missions failed", value: "\(store.stats.failed)")
                    LabeledContent("Current streak", value: "\(store.stats.currentStreak)")
                    LabeledContent("Best streak", value: "\(store.stats.bestStreak)")
                    Button("Reset stats", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .confirmationDialog("Reset your earnings and streaks?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset stats", role: .destructive) { store.resetStats() }
            }
        }
        .tint(style.controlTint)
    }
}
