import Foundation

/// Small, dependency-free geometry helpers (great-circle math on a sphere).
enum GeoMath {
    static let earthRadiusMeters = 6_371_000.0

    private static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

    /// Haversine distance in meters between two points.
    static func distance(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let lat1 = radians(a.latitude), lat2 = radians(b.latitude)
        let dLat = lat2 - lat1
        let dLon = radians(b.longitude - a.longitude)
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(h), sqrt(max(0, 1 - h)))
        return earthRadiusMeters * c
    }

    /// Initial compass bearing from `a` to `b`, in degrees 0..<360 (0 = north).
    static func bearing(from a: GeoPoint, to b: GeoPoint) -> Double {
        let lat1 = radians(a.latitude), lat2 = radians(b.latitude)
        let dLon = radians(b.longitude - a.longitude)
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let result = degrees(atan2(y, x))
        return (result + 360).truncatingRemainder(dividingBy: 360)
    }

    /// The point reached by travelling `meters` from `start` on compass `bearingDegrees`.
    static func offset(_ start: GeoPoint, bearingDegrees: Double, meters: Double) -> GeoPoint {
        let angular = meters / earthRadiusMeters
        let bearing = radians(bearingDegrees)
        let lat1 = radians(start.latitude), lon1 = radians(start.longitude)
        let lat2 = asin(sin(lat1) * cos(angular) + cos(lat1) * sin(angular) * cos(bearing))
        let lon2 = lon1 + atan2(sin(bearing) * sin(angular) * cos(lat1),
                                cos(angular) - sin(lat1) * sin(lat2))
        var lon = degrees(lon2)
        lon = (lon + 540).truncatingRemainder(dividingBy: 360) - 180
        return GeoPoint(latitude: degrees(lat2), longitude: lon)
    }

    /// Eight-way compass label for a bearing, e.g. "NE".
    static func compassLabel(_ bearing: Double) -> String {
        let labels = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let normalized = (bearing.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let index = Int((normalized + 22.5) / 45) % 8
        return labels[index]
    }
}
