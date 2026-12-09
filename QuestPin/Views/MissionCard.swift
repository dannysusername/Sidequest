import SwiftUI

/// Bottom card for the mission picked on the map.
struct MissionCard: View {
    let mission: Mission
    let style: ThemeStyle
    let player: GeoPoint?
    let senderName: String
    let onStart: () -> Void
    let onStop: () -> Void
    let onDelete: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    if let sender = mission.sender, !sender.isEmpty {
                        Text(style.text("From \(sender)"))
                            .font(style.font(11, .heavy))
                            .foregroundStyle(style.secondary)
                    }
                    Text(style.text(mission.title))
                        .font(style.font(22, .black))
                        .lineLimit(2)
                    DifficultyPips(difficulty: mission.difficulty, style: style)
                }
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .black))
                        .frame(width: 30, height: 30)
                        .background(style.panelText.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }

            if !mission.objective.isEmpty {
                Text(mission.objective)
                    .font(style.font(15, .medium))
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 14) {
                Label(style.id.rewardText(mission.reward), systemImage: "trophy.fill")
                    .foregroundStyle(style.accent)
                if let minutes = mission.timeLimitMinutes {
                    Label("\(minutes) min", systemImage: "timer")
                }
                if let player {
                    Label(distanceText(GeoMath.distance(player, mission.target)), systemImage: "location.fill")
                }
            }
            .font(style.font(13, .bold))

            if let place = mission.placeName, !place.isEmpty {
                Label(place, systemImage: "mappin.and.ellipse")
                    .font(style.font(12, .medium))
                    .opacity(0.8)
                    .lineLimit(1)
            }

            HStack(spacing: 10) {
                if mission.status == .active {
                    actionButton("Stop", symbol: "stop.fill", filled: false, action: onStop)
                } else {
                    actionButton("Start", symbol: "play.fill", filled: true, action: onStart)
                }
                ShareLink(item: MissionCodec.shareMessage(for: mission, sender: senderName, rewardText: style.id.rewardText(mission.reward))) {
                    buttonLabel("Send", symbol: "paperplane.fill", filled: false)
                }
                .buttonStyle(.plain)
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 46, height: 44)
                        .background(style.panelText.opacity(0.1), in: RoundedRectangle(cornerRadius: style.corner))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete mission")
            }
        }
        .hudPanel(style, padding: 16)
    }

    private func actionButton(_ title: String, symbol: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) { buttonLabel(title, symbol: symbol, filled: filled) }
            .buttonStyle(.plain)
    }

    private func buttonLabel(_ title: String, symbol: String, filled: Bool) -> some View {
        Label(style.text(title), systemImage: symbol)
            .font(style.font(16, .black))
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(filled ? style.panel : style.panelText)
            .background(filled ? style.accent : style.panelText.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: style.corner, style: .continuous))
    }
}

/// Full-screen "mission passed / failed" banner.
struct MissionResultView: View {
    let result: MissionResult
    let style: ThemeStyle
    let onDismiss: () -> Void

    @State private var shownPayout = 0
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 14) {
                Text(result.success ? style.id.successTitle : style.id.failureTitle)
                    .font(style.font(44, .black))
                    .foregroundStyle(result.success ? style.accent : style.secondary)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black, radius: 8)
                    .scaleEffect(appeared ? 1 : 1.6)
                    .opacity(appeared ? 1 : 0)

                Text(style.text(result.mission.title))
                    .font(style.font(20, .heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                if result.success {
                    Text("+ " + style.id.rewardText(shownPayout))
                        .font(style.font(34, .black).monospacedDigit())
                        .foregroundStyle(style.accent)
                        .contentTransition(.numericText())
                    if result.payout > result.mission.reward {
                        Text(style.text("Speed bonus +\(style.id.rewardText(result.payout - result.mission.reward))"))
                            .font(style.font(14, .bold))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }

                if let elapsed = result.elapsed {
                    Text(style.text("Time \(MissionEngine.clock(elapsed))"))
                        .font(style.font(15, .bold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.85))
                }

                Text(style.text("Tap to continue"))
                    .font(style.font(12, .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.top, 20)
            }
            .padding(32)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDismiss)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { appeared = true }
            withAnimation(.easeOut(duration: 1.2).delay(0.3)) { shownPayout = result.payout }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Double tap to continue")
    }
}
