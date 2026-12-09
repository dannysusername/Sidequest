import XCTest
@testable import QuestPin

final class MissionCodecTests: XCTestCase {
    private let sample = Mission(
        title: "The Caffeine Heist",
        objective: "Grab two iced lattes. One is for me 😤",
        target: GeoPoint(latitude: 25.7617, longitude: -80.1918),
        placeName: "Café Ñandú & Co.",
        radiusMeters: 100,
        reward: 2_500,
        timeLimitMinutes: 20,
        difficulty: .hard
    )

    func testRoundTripThroughLink() throws {
        let url = MissionCodec.encode(sample, sender: "Danny")
        XCTAssertEqual(url.scheme, "questpin")
        XCTAssertEqual(url.host, "mission")

        let decoded = try MissionCodec.decode(url)
        XCTAssertEqual(decoded.title, sample.title)
        XCTAssertEqual(decoded.objective, sample.objective)
        XCTAssertEqual(decoded.placeName, sample.placeName)
        XCTAssertEqual(decoded.target.latitude, sample.target.latitude, accuracy: 0.000001)
        XCTAssertEqual(decoded.target.longitude, sample.target.longitude, accuracy: 0.000001)
        XCTAssertEqual(decoded.radiusMeters, 100)
        XCTAssertEqual(decoded.reward, 2_500)
        XCTAssertEqual(decoded.timeLimitMinutes, 20)
        XCTAssertEqual(decoded.difficulty, .hard)
        XCTAssertEqual(decoded.sender, "Danny")
        XCTAssertEqual(decoded.status, .available)
        XCTAssertNotEqual(decoded.id, sample.id, "a received mission gets its own id")
    }

    func testBlankSenderIsDropped() throws {
        let decoded = try MissionCodec.decode(MissionCodec.encode(sample, sender: "   "))
        XCTAssertNil(decoded.sender)
    }

    func testDecodesFromWholeSharedMessage() throws {
        let message = MissionCodec.shareMessage(for: sample, sender: "Danny", rewardText: "$2,500")
        XCTAssertTrue(message.contains("questpin://mission?d="))
        XCTAssertTrue(message.contains("https://maps.apple.com/"))
        let decoded = try MissionCodec.decode(text: "Hey check this out:\n" + message)
        XCTAssertEqual(decoded.title, sample.title)
    }

    func testDecodesBarePayloadCode() throws {
        let url = MissionCodec.encode(sample, sender: nil)
        let code = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!.first!.value!
        let decoded = try MissionCodec.decode(text: "  \(code)\n")
        XCTAssertEqual(decoded.reward, sample.reward)
    }

    func testRejectsOtherLinks() {
        XCTAssertThrowsError(try MissionCodec.decode(URL(string: "https://example.com/mission?d=abc")!)) { error in
            XCTAssertEqual(error as? MissionCodec.CodecError, .notAMissionLink)
        }
        XCTAssertThrowsError(try MissionCodec.decode(URL(string: "questpin://mission")!))
        XCTAssertThrowsError(try MissionCodec.decode(text: ""))
    }

    func testRejectsGarbagePayload() {
        XCTAssertThrowsError(try MissionCodec.decode(URL(string: "questpin://mission?d=not-valid-json")!)) { error in
            XCTAssertEqual(error as? MissionCodec.CodecError, .badPayload)
        }
    }

    func testRejectsImpossibleCoordinates() {
        let payload = MissionCodec.Payload(t: "Bad", o: "", la: 123, lo: 0, p: nil, r: 50, rw: 10, tl: nil, df: "easy", f: nil)
        XCTAssertThrowsError(try MissionCodec.mission(from: payload, now: Date()))
    }

    func testClampsHostileValues() throws {
        let payload = MissionCodec.Payload(t: String(repeating: "x", count: 500), o: "", la: 1, lo: 1, p: nil,
                                           r: 1_000_000, rw: -50, tl: -5, df: "impossible", f: nil)
        let mission = try MissionCodec.mission(from: payload, now: Date())
        XCTAssertEqual(mission.title.count, Mission.maxTitleLength)
        XCTAssertEqual(mission.radiusMeters, 1_000)
        XCTAssertEqual(mission.reward, 0)
        XCTAssertNil(mission.timeLimitMinutes)
        XCTAssertEqual(mission.difficulty, .normal)
    }

    func testBase64URLHasNoUnsafeCharacters() {
        let data = Data((0...255).map { UInt8($0) })
        let encoded = MissionCodec.base64URLEncode(data)
        XCTAssertFalse(encoded.contains("+") || encoded.contains("/") || encoded.contains("="))
        XCTAssertEqual(MissionCodec.base64URLDecode(encoded), data)
    }
}
