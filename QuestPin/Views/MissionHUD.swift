import SwiftUI

/// Top-of-screen tracker for the mission in progress.
struct MissionHUD: View {
    let mission: Mission
    let style: ThemeStyle
    let player: GeoPoint?
    let heading: Double?
    let now: Date
    let travelTime: TimeInterval?
    let onStop: () -> Void

    private var distance: Double? { player.map { GeoMath.distance($0, mission.target) } }
    private var bearing: Double? { player.map { GeoMath.bearing(from: $0, to: mission.target) } }
    private var remaining: TimeInterval? { MissionEngine.timeRemaining(for: mission, now: now) }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            pointer

            VStack(alignment: .leading, spacing: 4) {
                Text(style.text(mission.title))
                    .font(style.font(18, .black))
                    .lineLimit(1)
                if !mission.objective.isEmpty {
                    Text(mission.objective)
                        .font(style.font(13, .medium))
                        .lineLimit(2)
                        .opacity(0.85)
                }
                // Drop the reward, then the travel time, rather than squash the distance.
                ViewThatFits(in: .horizontal) {
                    statsRow(showTravel: true, showReward: true)
                    statsRow(showTravel: true, showReward: false)
                    statsRow(showTravel: false, showReward: false)
                }
                .font(style.font(12, .bold))
                .labelStyle(.titleAndIcon)
            }
            Spacer(minLength: 0)

            VStack(alignment: .trailing, spacing: 6) {
                if let remaining {
                    Text(MissionEngine.clock(remaining))
                        .font(style.font(22, .black).monospacedDigit())
                        .foregroundStyle(remaining < 60 ? style.secondary : style.accent)
                        .contentTransition(.numericText(countsDown: true))
                }
                Button(action: onStop) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .black))
                        .frame(width: 30, height: 30)
                        .background(style.panelText.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Stop mission")
            }
        }
        .hudPanel(style)
    }

    /// Arrow that points toward the target, relative to which way the phone faces when a compass is available.
    private var pointer: some View {
        let angle = (bearing ?? 0) - (heading ?? 0)
        return ZStack {
            Circle().stroke(style.accent.opacity(0.5), lineWidth: 2)
            Image(systemName: "location.north.fill")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(style.accent)
                .rotationEffect(.degrees(angle))
                .animation(.easeOut(duration: 0.3), value: angle)
            if let bearing, heading == nil {
                Text(GeoMath.compassLabel(bearing))
                    .font(style.font(9, .black))
                    .offset(y: 20)
            }
        }
        .frame(width: 48, height: 48)
        .opacity(bearing == nil ? 0.4 : 1)
        .accessibilityHidden(true)
    }

    private func statsRow(showTravel: Bool, showReward: Bool) -> some View {
        HStack(spacing: 10) {
            if let distance {
                Label(distanceText(distance), systemImage: "location.fill")
            } else {
                Label("Finding you…", systemImage: "location.slash")
            }
            if showTravel, let travelTime {
                Label(etaText(travelTime), systemImage: "clock")
            }
            if showReward {
                Text(style.id.rewardText(mission.reward))
                    .foregroundStyle(style.accent)
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    private func etaText(_ seconds: TimeInterval) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}

/// Big centered banner shown for a moment when a mission starts.
struct StartBanner: View {
    let title: String
    let subtitle: String
    let style: ThemeStyle

    var body: some View {
        VStack(spacing: 6) {
            Text(style.text(title))
                .font(style.font(40, .black))
                .foregroundStyle(style.accent)
                .shadow(color: .black.opacity(0.8), radius: 6)
            Text(style.text(subtitle))
                .font(style.font(18, .heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.8), radius: 4)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [.clear, .black.opacity(0.65), .clear], startPoint: .leading, endPoint: .trailing)
        )
        .allowsHitTesting(false)
    }
}
