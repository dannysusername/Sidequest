import XCTest
@testable import QuestPin

final class GeoMathTests: XCTestCase {
    func testDistanceBetweenSamePointIsZero() {
        let p = GeoPoint(latitude: 25.7617, longitude: -80.1918)
        XCTAssertEqual(GeoMath.distance(p, p), 0, accuracy: 0.001)
    }

    func testOneDegreeOfLatitudeIsAbout111Km() {
        let a = GeoPoint(latitude: 0, longitude: 0)
        let b = GeoPoint(latitude: 1, longitude: 0)
        XCTAssertEqual(GeoMath.distance(a, b), 111_195, accuracy: 50)
    }

    func testKnownCityDistance() {
        // Miami to Orlando is roughly 330 km in a straight line.
        let miami = GeoPoint(latitude: 25.7617, longitude: -80.1918)
        let orlando = GeoPoint(latitude: 28.5384, longitude: -81.3789)
        XCTAssertEqual(GeoMath.distance(miami, orlando), 330_000, accuracy: 10_000)
    }

    func testBearingCardinalDirections() {
        let origin = GeoPoint(latitude: 10, longitude: 10)
        XCTAssertEqual(GeoMath.bearing(from: origin, to: GeoPoint(latitude: 11, longitude: 10)), 0, accuracy: 0.5)
        XCTAssertEqual(GeoMath.bearing(from: origin, to: GeoPoint(latitude: 10, longitude: 11)), 90, accuracy: 0.5)
        XCTAssertEqual(GeoMath.bearing(from: origin, to: GeoPoint(latitude: 9, longitude: 10)), 180, accuracy: 0.5)
        XCTAssertEqual(GeoMath.bearing(from: origin, to: GeoPoint(latitude: 10, longitude: 9)), 270, accuracy: 0.5)
    }

    func testOffsetRoundTripsWithDistanceAndBearing() {
        let start = GeoPoint(latitude: 25.7617, longitude: -80.1918)
        for bearing in stride(from: 0.0, to: 360, by: 45) {
            let end = GeoMath.offset(start, bearingDegrees: bearing, meters: 500)
            XCTAssertEqual(GeoMath.distance(start, end), 500, accuracy: 0.5)
            let back = GeoMath.bearing(from: start, to: end)
            let diff = abs(((back - bearing) + 540).truncatingRemainder(dividingBy: 360) - 180)
            XCTAssertLessThan(diff, 0.5, "bearing \(bearing) came back as \(back)")
        }
    }

    func testOffsetWrapsAcrossDateLine() {
        let start = GeoPoint(latitude: 0, longitude: 179.999)
        let end = GeoMath.offset(start, bearingDegrees: 90, meters: 1_000)
        XCTAssertTrue(end.isValid)
        XCTAssertLessThan(end.longitude, 0)
    }

    func testCompassLabels() {
        XCTAssertEqual(GeoMath.compassLabel(0), "N")
        XCTAssertEqual(GeoMath.compassLabel(44), "NE")
        XCTAssertEqual(GeoMath.compassLabel(90), "E")
        XCTAssertEqual(GeoMath.compassLabel(200), "S")
        XCTAssertEqual(GeoMath.compassLabel(350), "N")
        XCTAssertEqual(GeoMath.compassLabel(-90), "W")
    }
}
