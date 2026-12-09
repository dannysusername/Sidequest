import Foundation

/// The map themes. Each one is an original look inspired by a kind of game,
/// not a copy of any particular game's art, names or fonts.
enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case sunsetSyndicate
    case extractionOps
    case blockWorld
    case stormCircle
    case emberRealm
    case pixelQuest
    case orbitalHUD
    case dustRunner

    var id: String { rawValue }

    var name: String {
        switch self {
        case .sunsetSyndicate: return "Sunset Syndicate"
        case .extractionOps: return "Extraction Ops"
        case .blockWorld: return "Block World"
        case .stormCircle: return "Storm Circle"
        case .emberRealm: return "Ember Realm"
        case .pixelQuest: return "8-Bit Quest"
        case .orbitalHUD: return "Orbital HUD"
        case .dustRunner: return "Dust Runner"
        }
    }

    /// The kind of game the theme is going for.
    var genre: String {
        switch self {
        case .sunsetSyndicate: return "Open-world crime"
        case .extractionOps: return "Extraction shooter"
        case .blockWorld: return "Blocky sandbox"
        case .stormCircle: return "Battle royale"
        case .emberRealm: return "Fantasy RPG"
        case .pixelQuest: return "Retro arcade"
        case .orbitalHUD: return "Sci-fi shooter"
        case .dustRunner: return "Post-apocalyptic"
        }
    }

    var tagline: String {
        switch self {
        case .sunsetSyndicate: return "Neon sunsets, palm-lined streets, big scores."
        case .extractionOps: return "Gray satellite intel. Get in, grab it, get out."
        case .blockWorld: return "Bright, chunky and built out of squares."
        case .stormCircle: return "The circle is closing. Reach it before it does."
        case .emberRealm: return "An old parchment map and a quest worth gold."
        case .pixelQuest: return "Green phosphor, scanlines and a high score."
        case .orbitalHUD: return "Tactical overlay from orbit. Objective marked."
        case .dustRunner: return "Rust, dust and scrap. Survive the run."
        }
    }

    var rewardUnit: String {
        switch self {
        case .sunsetSyndicate: return "$"
        case .extractionOps: return "loot"
        case .blockWorld: return "coins"
        case .stormCircle: return "XP"
        case .emberRealm: return "gold"
        case .pixelQuest: return "pts"
        case .orbitalHUD: return "credits"
        case .dustRunner: return "scrap"
        }
    }

    /// Shows the reward in this theme's currency, e.g. "$500" or "500 gold".
    func rewardText(_ amount: Int) -> String {
        let number = amount.formatted()
        return rewardUnit == "$" ? "$\(number)" : "\(number) \(rewardUnit)"
    }

    var successTitle: String {
        switch self {
        case .sunsetSyndicate: return "JOB DONE"
        case .extractionOps: return "EXTRACTED"
        case .blockWorld: return "STAGE CLEAR!"
        case .stormCircle: return "MADE THE CIRCLE"
        case .emberRealm: return "Quest Fulfilled"
        case .pixelQuest: return "LEVEL CLEAR"
        case .orbitalHUD: return "OBJECTIVE SECURED"
        case .dustRunner: return "SURVIVED"
        }
    }

    var failureTitle: String {
        switch self {
        case .sunsetSyndicate: return "JOB BLOWN"
        case .extractionOps: return "SIGNAL LOST"
        case .blockWorld: return "OOF! TRY AGAIN"
        case .stormCircle: return "CAUGHT BY THE STORM"
        case .emberRealm: return "Quest Abandoned"
        case .pixelQuest: return "GAME OVER"
        case .orbitalHUD: return "OBJECTIVE LOST"
        case .dustRunner: return "OUT OF TIME"
        }
    }

    var startTitle: String {
        switch self {
        case .sunsetSyndicate: return "NEW JOB"
        case .extractionOps: return "RAID START"
        case .blockWorld: return "GO!"
        case .stormCircle: return "DROP IN"
        case .emberRealm: return "A Quest Begins"
        case .pixelQuest: return "PLAYER 1 READY"
        case .orbitalHUD: return "MISSION LIVE"
        case .dustRunner: return "HIT THE ROAD"
        }
    }

    /// Whether the theme draws a shrinking circle around a timed mission's target.
    var drawsZone: Bool {
        switch self {
        case .stormCircle, .extractionOps, .dustRunner: return true
        default: return false
        }
    }
}
