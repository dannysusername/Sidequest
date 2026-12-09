import Foundation

/// Ideas for the "random mission" button. Each one names a kind of real place
/// to search for nearby, so the mission lands somewhere you can actually go.
struct MissionTemplate: Equatable {
    var title: String
    var objective: String
    var searchQuery: String
    var reward: Int
    var timeLimitMinutes: Int?
    var difficulty: MissionDifficulty

    static let all: [MissionTemplate] = [
        MissionTemplate(title: "The Caffeine Heist", objective: "Get to the coffee shop and walk out with the goods.", searchQuery: "coffee", reward: 750, timeLimitMinutes: 20, difficulty: .normal),
        MissionTemplate(title: "Supply Run", objective: "Reach the store and restock: snacks, water, the essentials.", searchQuery: "grocery store", reward: 1_200, timeLimitMinutes: 30, difficulty: .normal),
        MissionTemplate(title: "Clear Your Head", objective: "Make it to the park and take one lap.", searchQuery: "park", reward: 600, timeLimitMinutes: nil, difficulty: .easy),
        MissionTemplate(title: "Fuel Stop", objective: "Roll up to the gas station before the tank runs dry.", searchQuery: "gas station", reward: 900, timeLimitMinutes: 15, difficulty: .normal),
        MissionTemplate(title: "Iron Trial", objective: "Get to the gym and finish a full workout.", searchQuery: "gym", reward: 2_000, timeLimitMinutes: nil, difficulty: .hard),
        MissionTemplate(title: "The Library Job", objective: "Infiltrate the library. Study for one hour. Leave quietly.", searchQuery: "library", reward: 1_500, timeLimitMinutes: nil, difficulty: .hard),
        MissionTemplate(title: "Taco Recon", objective: "Find the taco spot and report back on the best order.", searchQuery: "tacos", reward: 800, timeLimitMinutes: 25, difficulty: .easy),
        MissionTemplate(title: "Sugar Rush", objective: "Reach the bakery before the good stuff sells out.", searchQuery: "bakery", reward: 700, timeLimitMinutes: 20, difficulty: .easy),
        MissionTemplate(title: "Pharmacy Pickup", objective: "Get to the pharmacy and grab what's on the list.", searchQuery: "pharmacy", reward: 650, timeLimitMinutes: 30, difficulty: .easy),
        MissionTemplate(title: "Speed Run", objective: "Reach the nearest landmark as fast as you can.", searchQuery: "landmark", reward: 3_000, timeLimitMinutes: 10, difficulty: .legendary)
    ]

    /// A mission dropped at a fixed offset from the player, used when place search finds nothing.
    static func fallbackTarget(near player: GeoPoint, seed: Double) -> GeoPoint {
        let bearing = (seed * 360).truncatingRemainder(dividingBy: 360)
        let distance = 250 + (seed * 1000).truncatingRemainder(dividingBy: 550)
        return GeoMath.offset(player, bearingDegrees: bearing, meters: distance)
    }
}
