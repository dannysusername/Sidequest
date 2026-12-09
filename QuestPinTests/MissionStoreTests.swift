import XCTest
@testable import QuestPin

final class MissionStoreTests: XCTestCase {
    private let target = GeoPoint(latitude: 25.7617, longitude: -80.1918)
    private let t0 = Date(timeIntervalSince1970: 2_000_000)

    func testOnlyOneActiveMission() {
        let store = MissionStore(fileURL: nil)
        let a = Mission(title: "A", objective: "", target: target)
        let b = Mission(title: "B", objective: "", target: target)
        store.add(a)
        store.add(b)
        store.start(id: a.id, now: t0)
        store.start(id: b.id, now: t0)
        XCTAssertEqual(store.activeMission?.id, b.id)
        XCTAssertEqual(store.mission(id: a.id)?.status, .available)
    }

    func testArrivalCompletesAndPays() {
        let store = MissionStore(fileURL: nil)
        let mission = Mission(title: "Go", objective: "", target: target, reward: 400)
        store.add(mission)
        store.start(id: mission.id, now: t0)

        let far = GeoMath.offset(target, bearingDegrees: 0, meters: 300)
        XCTAssertEqual(store.tick(player: far, horizontalAccuracy: 5, now: t0.addingTimeInterval(10)),
                       .inProgress(distance: GeoMath.distance(far, target), timeRemaining: nil))
        XCTAssertNil(store.lastResult)

        XCTAssertEqual(store.tick(player: target, horizontalAccuracy: 5, now: t0.addingTimeInterval(90)), .arrived)
        XCTAssertEqual(store.mission(id: mission.id)?.status, .completed)
        XCTAssertEqual(store.stats.totalReward, 400)
        XCTAssertEqual(store.stats.completed, 1)
        XCTAssertEqual(store.lastResult?.success, true)
        XCTAssertEqual(store.lastResult?.elapsed ?? 0, 90, accuracy: 0.001)
        XCTAssertNil(store.activeMission)
    }

    func testTimeoutFailsAndBreaksStreak() {
        let store = MissionStore(fileURL: nil)
        let quick = Mission(title: "Quick", objective: "", target: target, reward: 100)
        let timed = Mission(title: "Timed", objective: "", target: target, timeLimitMinutes: 5)
        store.add(quick)
        store.add(timed)

        store.start(id: quick.id, now: t0)
        store.tick(player: target, horizontalAccuracy: 5, now: t0)
        XCTAssertEqual(store.stats.currentStreak, 1)

        store.start(id: timed.id, now: t0)
        store.tick(player: nil, horizontalAccuracy: nil, now: t0.addingTimeInterval(301))
        XCTAssertEqual(store.mission(id: timed.id)?.status, .failed)
        XCTAssertEqual(store.stats.failed, 1)
        XCTAssertEqual(store.stats.currentStreak, 0)
        XCTAssertEqual(store.stats.bestStreak, 1)
        XCTAssertEqual(store.lastResult?.success, false)
    }

    func testReplayAndClearFinished() {
        let store = MissionStore(fileURL: nil)
        let mission = Mission(title: "Loop", objective: "", target: target)
        store.add(mission)
        store.start(id: mission.id, now: t0)
        store.forfeitActive(now: t0)
        XCTAssertEqual(store.finishedMissions.count, 1)

        store.replay(id: mission.id)
        XCTAssertEqual(store.openMissions.first?.status, .available)

        store.start(id: mission.id, now: t0)
        store.forfeitActive(now: t0)
        store.clearFinished()
        XCTAssertTrue(store.missions.isEmpty)
    }

    func testSavesAndLoadsFromDisk() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("questpin-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let first = MissionStore(fileURL: url)
        let mission = Mission(title: "Persist me", objective: "Still here?", target: target, reward: 42)
        first.add(mission)
        first.start(id: mission.id, now: t0)
        first.tick(player: target, horizontalAccuracy: 5, now: t0)

        let second = MissionStore(fileURL: url)
        XCTAssertEqual(second.missions.count, 1)
        XCTAssertEqual(second.missions.first?.title, "Persist me")
        XCTAssertEqual(second.missions.first?.status, .completed)
        XCTAssertEqual(second.stats.totalReward, 42)
    }
}
