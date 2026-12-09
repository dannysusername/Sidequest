import Foundation
import Observation

/// What the result screen shows after a mission ends.
struct MissionResult: Identifiable, Equatable {
    let id = UUID()
    let mission: Mission
    let success: Bool
    let payout: Int
    let elapsed: TimeInterval?
}

/// Holds every mission and the player's totals, and saves them to disk.
@Observable
final class MissionStore {
    private(set) var missions: [Mission] = []
    private(set) var stats = PlayerStats()
    /// Set when a mission ends; the map shows a full-screen banner for it.
    var lastResult: MissionResult?

    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored private let persists: Bool

    private struct SaveFile: Codable {
        var missions: [Mission]
        var stats: PlayerStats
    }

    /// - Parameter fileURL: where to save. Pass `nil` for an in-memory store (tests, previews).
    init(fileURL: URL? = MissionStore.defaultFileURL()) {
        if let fileURL {
            self.fileURL = fileURL
            self.persists = true
        } else {
            self.fileURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("unused.json")
            self.persists = false
        }
        load()
    }

    static func defaultFileURL() -> URL? {
        let fm = FileManager.default
        guard let dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("questpin-missions.json")
    }

    // MARK: Queries

    var activeMission: Mission? { missions.first { $0.status == .active } }

    var openMissions: [Mission] {
        missions.filter { !$0.isFinished }.sorted { lhs, rhs in
            if lhs.status != rhs.status { return lhs.status == .active }
            return lhs.createdAt > rhs.createdAt
        }
    }

    var finishedMissions: [Mission] {
        missions.filter(\.isFinished).sorted { ($0.finishedAt ?? $0.createdAt) > ($1.finishedAt ?? $1.createdAt) }
    }

    func mission(id: UUID?) -> Mission? {
        guard let id else { return nil }
        return missions.first { $0.id == id }
    }

    // MARK: Changes

    func add(_ mission: Mission) {
        missions.append(mission)
        save()
    }

    func update(_ mission: Mission) {
        guard let index = missions.firstIndex(where: { $0.id == mission.id }) else { return }
        missions[index] = mission
        save()
    }

    func delete(id: UUID) {
        missions.removeAll { $0.id == id }
        save()
    }

    func clearFinished() {
        missions.removeAll(where: \.isFinished)
        save()
    }

    /// Starts a mission. Only one runs at a time, so any other active one goes back to available.
    func start(id: UUID, now: Date = Date()) {
        for index in missions.indices where missions[index].status == .active && missions[index].id != id {
            missions[index].status = .available
            missions[index].startedAt = nil
        }
        guard let index = missions.firstIndex(where: { $0.id == id }) else { return }
        missions[index].status = .active
        missions[index].startedAt = now
        missions[index].finishedAt = nil
        save()
    }

    /// Stops the active mission without passing or failing it.
    func abandonActive() {
        guard let index = missions.firstIndex(where: { $0.status == .active }) else { return }
        missions[index].status = .available
        missions[index].startedAt = nil
        save()
    }

    /// Gives up on the active mission and counts it as failed.
    func forfeitActive(now: Date = Date()) {
        guard let mission = activeMission else { return }
        finish(id: mission.id, success: false, now: now)
    }

    /// Puts a finished mission back on the board.
    func replay(id: UUID) {
        guard let index = missions.firstIndex(where: { $0.id == id }) else { return }
        missions[index].status = .available
        missions[index].startedAt = nil
        missions[index].finishedAt = nil
        save()
    }

    /// Runs the rules against the latest location and time. Called every second and on every location update.
    @discardableResult
    func tick(player: GeoPoint?, horizontalAccuracy: Double?, now: Date = Date()) -> MissionCheck {
        guard let mission = activeMission else { return .idle }
        let check = MissionEngine.evaluate(mission, player: player, horizontalAccuracy: horizontalAccuracy, now: now)
        switch check {
        case .arrived: finish(id: mission.id, success: true, now: now)
        case .expired: finish(id: mission.id, success: false, now: now)
        case .idle, .inProgress: break
        }
        return check
    }

    private func finish(id: UUID, success: Bool, now: Date) {
        guard let index = missions.firstIndex(where: { $0.id == id }) else { return }
        let mission = missions[index]
        let payout = success ? MissionEngine.payout(for: mission, completedAt: now) : 0
        let elapsed = mission.startedAt.map { now.timeIntervalSince($0) }

        missions[index].status = success ? .completed : .failed
        missions[index].finishedAt = now
        if success { stats.recordCompletion(reward: payout) } else { stats.recordFailure() }

        lastResult = MissionResult(mission: missions[index], success: success, payout: payout, elapsed: elapsed)
        save()
    }

    func resetStats() {
        stats = PlayerStats()
        save()
    }

    // MARK: Disk

    private func load() {
        guard persists, let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(SaveFile.self, from: data) else { return }
        missions = file.missions
        stats = file.stats
    }

    private func save() {
        guard persists else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(SaveFile(missions: missions, stats: stats)) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }
}
