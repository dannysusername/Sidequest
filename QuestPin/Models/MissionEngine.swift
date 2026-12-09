import Foundation

/// What a mission looks like right now, given where the player is and the time.
enum MissionCheck: Equatable {
    /// Not started, or already finished.
    case idle
    /// Running. `distance` is nil until the first location fix.
    case inProgress(distance: Double?, timeRemaining: TimeInterval?)
    /// The player is inside the target radius.
    case arrived
    /// The timer ran out before the player arrived.
    case expired
}

/// Pure rules for missions, kept apart from UI and storage so they are easy to test.
enum MissionEngine {
    /// Extra slack added to the radius to absorb GPS noise.
    static let gpsTolerance: Double = 10

    static func timeRemaining(for mission: Mission, now: Date) -> TimeInterval? {
        guard let deadline = mission.deadline else { return nil }
        return max(0, deadline.timeIntervalSince(now))
    }

    static func evaluate(_ mission: Mission, player: GeoPoint?, horizontalAccuracy: Double? = nil, now: Date) -> MissionCheck {
        guard mission.status == .active else { return .idle }

        let distance = player.map { GeoMath.distance($0, mission.target) }

        // Arrival wins over the timer when both happen on the same tick.
        if let distance, isInside(distance: distance, radius: mission.radiusMeters, accuracy: horizontalAccuracy) {
            return .arrived
        }
        if let deadline = mission.deadline, now >= deadline {
            return .expired
        }
        return .inProgress(distance: distance, timeRemaining: timeRemaining(for: mission, now: now))
    }

    /// A fix counts as inside when the distance is within the radius plus tolerance.
    /// Very poor fixes (worse than 3x the radius) are ignored so a jumpy GPS can't complete a mission.
    static func isInside(distance: Double, radius: Double, accuracy: Double?) -> Bool {
        if let accuracy, accuracy < 0 || accuracy > max(100, radius * 3) { return false }
        return distance <= radius + gpsTolerance
    }

    /// Radius of the shrinking "zone" circle drawn by zone-style themes.
    /// Starts at `startRadius` when the mission begins and closes to the target radius at the deadline.
    /// Missions without a timer keep a steady circle at the start size.
    static func zoneRadius(for mission: Mission, now: Date, startRadius: Double) -> Double {
        let floor = mission.radiusMeters
        let start = max(startRadius, floor)
        guard let startedAt = mission.startedAt, let deadline = mission.deadline else { return start }
        let total = deadline.timeIntervalSince(startedAt)
        guard total > 0 else { return floor }
        let progress = min(1, max(0, now.timeIntervalSince(startedAt) / total))
        return start - (start - floor) * progress
    }

    /// Reward actually paid: a bonus for beating a timer with time to spare.
    static func payout(for mission: Mission, completedAt: Date) -> Int {
        let base = max(0, mission.reward)
        guard let startedAt = mission.startedAt, let deadline = mission.deadline else { return base }
        let total = deadline.timeIntervalSince(startedAt)
        guard total > 0 else { return base }
        let leftFraction = max(0, deadline.timeIntervalSince(completedAt)) / total
        // Up to +50% for finishing instantly, scaled by time left.
        let bonus = Double(base) * 0.5 * min(1, leftFraction)
        return base + Int(bonus.rounded())
    }

    /// "MM:SS" or "H:MM:SS" countdown text.
    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}
