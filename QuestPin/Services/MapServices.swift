import CoreLocation
import MapKit

extension GeoPoint {
    init(_ coordinate: CLLocationCoordinate2D) {
        self.init(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

/// A place found by Apple Maps search.
struct FoundPlace: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let subtitle: String
    let point: GeoPoint
}

/// Apple Maps place search and directions. Both are free and need no API key.
enum MapServices {
    static func searchPlaces(_ query: String, near center: GeoPoint?, radiusMeters: Double = 4_000) async -> [FoundPlace] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = [.pointOfInterest, .address]
        if let center {
            request.region = MKCoordinateRegion(center: center.coordinate,
                                                latitudinalMeters: radiusMeters * 2,
                                                longitudinalMeters: radiusMeters * 2)
        }
        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }
        return response.mapItems.compactMap { (item: MKMapItem) -> FoundPlace? in
            let coordinate = item.placemark.coordinate
            guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
            let point = GeoPoint(coordinate)
            let subtitle = [item.placemark.thoroughfare, item.placemark.locality]
                .compactMap { $0 }
                .joined(separator: ", ")
            return FoundPlace(name: item.name ?? "Pinned place", subtitle: subtitle, point: point)
        }
        .sorted { (lhs: FoundPlace, rhs: FoundPlace) -> Bool in
            guard let center else { return false }
            return GeoMath.distance(center, lhs.point) < GeoMath.distance(center, rhs.point)
        }
    }

    enum Travel: String, CaseIterable, Identifiable {
        case walking, driving
        var id: String { rawValue }
        var label: String { self == .walking ? "Walk" : "Drive" }
        var symbol: String { self == .walking ? "figure.walk" : "car.fill" }
        var transportType: MKDirectionsTransportType { self == .walking ? .walking : .automobile }
    }

    static func route(from start: GeoPoint, to end: GeoPoint, travel: Travel) async -> MKRoute? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start.coordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end.coordinate))
        request.transportType = travel.transportType
        request.requestsAlternateRoutes = false
        let response = try? await MKDirections(request: request).calculate()
        return response?.routes.first
    }
}
