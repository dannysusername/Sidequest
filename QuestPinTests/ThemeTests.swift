import XCTest
@testable import QuestPin

final class ThemeTests: XCTestCase {
    func testThemeNamesAreUniqueAndFilled() {
        let names = ThemeID.allCases.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
        for theme in ThemeID.allCases {
            XCTAssertFalse(theme.name.isEmpty)
            XCTAssertFalse(theme.genre.isEmpty)
            XCTAssertFalse(theme.tagline.isEmpty)
            XCTAssertFalse(theme.successTitle.isEmpty)
            XCTAssertFalse(theme.failureTitle.isEmpty)
            XCTAssertFalse(theme.startTitle.isEmpty)
        }
    }

    func testRewardText() {
        XCTAssertEqual(ThemeID.sunsetSyndicate.rewardText(500), "$500")
        XCTAssertEqual(ThemeID.emberRealm.rewardText(500), "500 gold")
        XCTAssertEqual(ThemeID.blockWorld.rewardText(5), "5 coins")
    }

    func testThemeRawValuesAreStableForSavedSettings() {
        // The selected theme is saved by raw value, so renaming a case would reset users' choice.
        XCTAssertEqual(ThemeID(rawValue: "sunsetSyndicate"), .sunsetSyndicate)
        XCTAssertEqual(ThemeID(rawValue: "extractionOps"), .extractionOps)
        XCTAssertEqual(ThemeID.allCases.count, 8)
    }

    func testTemplatesAreUsable() {
        XCTAssertFalse(MissionTemplate.all.isEmpty)
        for template in MissionTemplate.all {
            XCTAssertLessThanOrEqual(template.title.count, Mission.maxTitleLength)
            XCTAssertFalse(template.searchQuery.isEmpty)
        }
        let player = GeoPoint(latitude: 25.7617, longitude: -80.1918)
        for seed in [0.0, 0.3, 0.77, 0.999] {
            let point = MissionTemplate.fallbackTarget(near: player, seed: seed)
            let distance = GeoMath.distance(player, point)
            XCTAssertGreaterThanOrEqual(distance, 249)
            XCTAssertLessThanOrEqual(distance, 801)
        }
    }
}
