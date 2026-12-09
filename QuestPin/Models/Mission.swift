import Foundation

/// A latitude/longitude pair that is Codable and free of CoreLocation,
/// so the mission logic can be unit tested anywhere.
struct GeoPoint: Codable, Hashable {
    var latitude: Double
    var longitude: Double

    init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }

    /// True when both values are real coordinates on Earth.
    var isValid: Bool {
        latitude.isFinite && longitude.isFinite &&
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

enum MissionDifficulty: String, Codable, CaseIterable, Identifiable {
    case easy, normal, hard, legendary

    var id: String { rawValue }

    var label: String {
        switch self {
        case .easy: return "Easy"
        case .normal: return "Normal"
        case .hard: return "Hard"
        case .legendary: return "Legendary"
        }
    }

    /// Number of filled "skull" pips shown in the HUD.
    var pips: Int {
        switch self {
        case .easy: return 1
        case .normal: return 2
        case .hard: return 3
        case .legendary: return 4
        }
    }
}

enum MissionStatus: String, Codable {
    case available   // created or received, not started yet
    case active      // the player is on it
    case completed
    case failed
}

/// One real-life mission: go to a place, do the thing, get the reward.
struct Mission: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var objective: String
    var target: GeoPoint
    /// Name of the place, if one was picked from search.
    var placeName: String?
    /// How close (in meters) the player must get for the mission to count.
    var radiusMeters: Double
    var reward: Int
    /// Optional time limit in minutes, counted from when the mission starts.
    var timeLimitMinutes: Int?
    var difficulty: MissionDifficulty
    /// Who sent the mission, when it came from someone else.
    var sender: String?
    var createdAt: Date
    var startedAt: Date?
    var finishedAt: Date?
    var status: MissionStatus

    init(
        id: UUID = UUID(),
        title: String,
        objective: String,
        target: GeoPoint,
        placeName: String? = nil,
        radiusMeters: Double = Mission.defaultRadius,
        reward: Int = 500,
        timeLimitMinutes: Int? = nil,
        difficulty: MissionDifficulty = .normal,
        sender: String? = nil,
        createdAt: Date = Date(),
        startedAt: Date? = nil,
        finishedAt: Date? = nil,
        status: MissionStatus = .available
    ) {
        self.id = id
        self.title = title
        self.objective = objective
        self.target = target
        self.placeName = placeName
        self.radiusMeters = radiusMeters
        self.reward = reward
        self.timeLimitMinutes = timeLimitMinutes
        self.difficulty = difficulty
        self.sender = sender
        self.createdAt = createdAt
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.status = status
    }

    static let defaultRadius: Double = 50
    static let radiusOptions: [Double] = [25, 50, 100, 200]
    static let timeLimitOptions: [Int?] = [nil, 5, 10, 15, 30, 60, 120]
    static let maxTitleLength = 60
    static let maxObjectiveLength = 280

    var isFinished: Bool { status == .completed || status == .failed }

    /// The moment the timer runs out, if this mission has a timer and has started.
    var deadline: Date? {
        guard let startedAt, let timeLimitMinutes else { return nil }
        return startedAt.addingTimeInterval(TimeInterval(timeLimitMinutes) * 60)
    }
}

/// Running totals shown in the HUD wallet.
struct PlayerStats: Codable, Equatable {
    var totalReward: Int = 0
    var completed: Int = 0
    var failed: Int = 0
    var bestStreak: Int = 0
    var currentStreak: Int = 0

    mutating func recordCompletion(reward: Int) {
        totalReward += max(0, reward)
        completed += 1
        currentStreak += 1
        bestStreak = max(bestStreak, currentStreak)
    }

    mutating func recordFailure() {
        failed += 1
        currentStreak = 0
    }
}
