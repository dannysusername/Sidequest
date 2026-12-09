import Foundation

/// Turns a mission into a link that can be texted to someone, and back again.
///
/// Link format: `questpin://mission?d=<base64url JSON>`
/// The JSON uses short keys to keep the link small.
enum MissionCodec {
    static let scheme = "questpin"
    static let host = "mission"
    static let queryKey = "d"

    enum CodecError: Error, Equatable {
        case notAMissionLink
        case badPayload
        case invalidMission
    }

    /// Wire format. Only what the receiver needs: no ids, dates or progress.
    struct Payload: Codable, Equatable {
        var v: Int = 1
        var t: String          // title
        var o: String          // objective
        var la: Double         // latitude
        var lo: Double         // longitude
        var p: String?         // place name
        var r: Double          // radius meters
        var rw: Int            // reward
        var tl: Int?           // time limit minutes
        var df: String         // difficulty
        var f: String?         // from (sender)
    }

    static func payload(for mission: Mission, sender: String?) -> Payload {
        let trimmedSender = sender?.trimmingCharacters(in: .whitespacesAndNewlines)
        return Payload(
            t: String(mission.title.prefix(Mission.maxTitleLength)),
            o: String(mission.objective.prefix(Mission.maxObjectiveLength)),
            la: (mission.target.latitude * 1_000_000).rounded() / 1_000_000,
            lo: (mission.target.longitude * 1_000_000).rounded() / 1_000_000,
            p: mission.placeName,
            r: mission.radiusMeters,
            rw: mission.reward,
            tl: mission.timeLimitMinutes,
            df: mission.difficulty.rawValue,
            f: (trimmedSender?.isEmpty ?? true) ? nil : trimmedSender
        )
    }

    static func encode(_ mission: Mission, sender: String?) -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        // Encoding a plain struct of strings and numbers cannot fail.
        let data = (try? encoder.encode(payload(for: mission, sender: sender))) ?? Data()
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.queryItems = [URLQueryItem(name: queryKey, value: base64URLEncode(data))]
        return components.url!
    }

    static func decode(_ url: URL, now: Date = Date()) throws -> Mission {
        guard url.scheme?.lowercased() == scheme,
              url.host?.lowercased() == host,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let value = components.queryItems?.first(where: { $0.name == queryKey })?.value
        else { throw CodecError.notAMissionLink }
        return try decodePayloadString(value, now: now)
    }

    /// Accepts anything a person might paste: the whole shared message, just the link, or just the code.
    static func decode(text: String, now: Date = Date()) throws -> Mission {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: "\(scheme)://", options: .caseInsensitive) {
            let tail = trimmed[range.lowerBound...]
            let linkText = tail.prefix { !$0.isWhitespace && $0 != "\"" && $0 != "<" && $0 != ">" }
            guard let url = URL(string: String(linkText)) else { throw CodecError.notAMissionLink }
            return try decode(url, now: now)
        }
        guard !trimmed.isEmpty else { throw CodecError.notAMissionLink }
        return try decodePayloadString(trimmed, now: now)
    }

    private static func decodePayloadString(_ value: String, now: Date) throws -> Mission {
        guard let data = base64URLDecode(value),
              let payload = try? JSONDecoder().decode(Payload.self, from: data)
        else { throw CodecError.badPayload }
        return try mission(from: payload, now: now)
    }

    static func mission(from payload: Payload, now: Date) throws -> Mission {
        let target = GeoPoint(latitude: payload.la, longitude: payload.lo)
        let title = payload.t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard target.isValid, !title.isEmpty else { throw CodecError.invalidMission }

        let radius = payload.r.isFinite ? min(max(payload.r, 10), 1_000) : Mission.defaultRadius
        let timeLimit = payload.tl.flatMap { $0 > 0 ? min($0, 24 * 60) : nil }
        return Mission(
            title: String(title.prefix(Mission.maxTitleLength)),
            objective: String(payload.o.prefix(Mission.maxObjectiveLength)),
            target: target,
            placeName: payload.p,
            radiusMeters: radius,
            reward: min(max(payload.rw, 0), 1_000_000),
            timeLimitMinutes: timeLimit,
            difficulty: MissionDifficulty(rawValue: payload.df) ?? .normal,
            sender: payload.f,
            createdAt: now,
            status: .available
        )
    }

    // MARK: base64url

    static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func base64URLDecode(_ string: String) -> Data? {
        var base64 = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder == 1 { return nil }
        if remainder > 0 { base64 += String(repeating: "=", count: 4 - remainder) }
        return Data(base64Encoded: base64)
    }

    /// Apple Maps link so someone without the app can still navigate there.
    static func appleMapsURL(for mission: Mission) -> URL {
        var components = URLComponents(string: "https://maps.apple.com/")!
        components.queryItems = [
            URLQueryItem(name: "ll", value: String(format: "%.6f,%.6f", mission.target.latitude, mission.target.longitude)),
            URLQueryItem(name: "q", value: mission.placeName ?? mission.title)
        ]
        return components.url!
    }

    /// The text that goes into the share sheet.
    static func shareMessage(for mission: Mission, sender: String?, rewardText: String) -> String {
        let from = sender?.trimmingCharacters(in: .whitespacesAndNewlines)
        var lines: [String] = []
        if let from, !from.isEmpty {
            lines.append("🎯 New mission from \(from): \(mission.title)")
        } else {
            lines.append("🎯 New mission: \(mission.title)")
        }
        if !mission.objective.isEmpty { lines.append(mission.objective) }
        var details = ["Reward: \(rewardText)"]
        if let minutes = mission.timeLimitMinutes { details.append("Time limit: \(minutes) min") }
        lines.append(details.joined(separator: " · "))
        lines.append("Accept it in QuestPin: \(encode(mission, sender: sender).absoluteString)")
        lines.append("Directions: \(appleMapsURL(for: mission).absoluteString)")
        return lines.joined(separator: "\n")
    }
}
