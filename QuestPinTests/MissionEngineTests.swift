import XCTest
@testable import QuestPin

final class MissionEngineTests: XCTestCase {
    private let target = GeoPoint(latitude: 25.7617, longitude: -80.1918)
    private let start = Date(timeIntervalSince1970: 1_000_000)

    private func activeMission(timeLimit: Int? = nil, radius: Double = 50, reward: Int = 1_000) -> Mission {
        Mission(title: "Test", objective: "", target: target, radiusMeters: radius, reward: reward,
                timeLimitMinutes: timeLimit, startedAt: start, status: .active)
    }

    func testIdleWhenNotActive() {
        var mission = activeMission()
        mission.status = .available
        XCTAssertEqual(MissionEngine.evaluate(mission, player: target, now: start), .idle)
    }

    func testArrivesInsideRadius() {
        let near = GeoMath.offset(target, bearingDegrees: 45, meters: 30)
        XCTAssertEqual(MissionEngine.evaluate(activeMission(), player: near, horizontalAccuracy: 10, now: start), .arrived)
    }

    func testToleranceCountsJustOutsideRadius() {
        let edge = GeoMath.offset(target, bearingDegrees: 0, meters: 55)
        XCTAssertEqual(MissionEngine.evaluate(activeMission(), player: edge, now: start), .arrived)
    }

    func testStillInProgressFarAway() {
        let far = GeoMath.offset(target, bearingDegrees: 0, meters: 400)
        guard case let .inProgress(distance, remaining) = MissionEngine.evaluate(activeMission(), player: far, now: start) else {
            return XCTFail("expected in progress")
        }
        XCTAssertEqual(distance ?? 0, 400, accuracy: 1)
        XCTAssertNil(remaining)
    }

    func testPoorGPSFixDoesNotComplete() {
        let near = GeoMath.offset(target, bearingDegrees: 0, meters: 20)
        let check = MissionEngine.evaluate(activeMission(), player: near, horizontalAccuracy: 500, now: start)
        if case .arrived = check { XCTFail("a 500 m fix should not complete a 50 m mission") }
    }

    func testExpiresAfterTimeLimit() {
        let far = GeoMath.offset(target, bearingDegrees: 0, meters: 400)
        let mission = activeMission(timeLimit: 10)
        XCTAssertEqual(MissionEngine.evaluate(mission, player: far, now: start.addingTimeInterval(601)), .expired)
        guard case let .inProgress(_, remaining) = MissionEngine.evaluate(mission, player: far, now: start.addingTimeInterval(60)) else {
            return XCTFail("expected in progress")
        }
        XCTAssertEqual(remaining ?? 0, 540, accuracy: 0.001)
    }

    func testArrivalBeatsExpiryOnSameTick() {
        let mission = activeMission(timeLimit: 1)
        XCTAssertEqual(MissionEngine.evaluate(mission, player: target, now: start.addingTimeInterval(120)), .arrived)
    }

    func testZoneShrinksFromStartToRadius() {
        let mission = activeMission(timeLimit: 10, radius: 50)
        XCTAssertEqual(MissionEngine.zoneRadius(for: mission, now: start, startRadius: 1_000), 1_000, accuracy: 0.001)
        XCTAssertEqual(MissionEngine.zoneRadius(for: mission, now: start.addingTimeInterval(300), startRadius: 1_000), 525, accuracy: 0.001)
        XCTAssertEqual(MissionEngine.zoneRadius(for: mission, now: start.addingTimeInterval(9_999), startRadius: 1_000), 50, accuracy: 0.001)
    }

    func testZoneStaysPutWithoutTimer() {
        XCTAssertEqual(MissionEngine.zoneRadius(for: activeMission(), now: start.addingTimeInterval(500), startRadius: 800), 800)
    }

    func testPayoutBonusForSpeed() {
        let mission = activeMission(timeLimit: 10, reward: 1_000)
        XCTAssertEqual(MissionEngine.payout(for: mission, completedAt: start), 1_500)
        XCTAssertEqual(MissionEngine.payout(for: mission, completedAt: start.addingTimeInterval(300)), 1_250)
        XCTAssertEqual(MissionEngine.payout(for: mission, completedAt: start.addingTimeInterval(600)), 1_000)
        XCTAssertEqual(MissionEngine.payout(for: activeMission(reward: 700), completedAt: start), 700)
    }

    func testClockFormatting() {
        XCTAssertEqual(MissionEngine.clock(0), "00:00")
        XCTAssertEqual(MissionEngine.clock(65), "01:05")
        XCTAssertEqual(MissionEngine.clock(59.2), "01:00")
        XCTAssertEqual(MissionEngine.clock(3_725), "1:02:05")
    }
}
