import Foundation

/// A launch mode for screenshots and quick looks, switched on with launch arguments:
///
///     -QPDemo YES                     seed sample missions around a fixed spot (nothing is saved)
///     -themeID extractionOps          pick a map style
///     -QPSheet themes|create|list|profile|importLink   open a screen on launch
///     -QPResult passed|failed         show the end-of-mission banner
///
/// Launch arguments land in UserDefaults' argument domain, so they never touch saved settings.
enum DemoMode {
    static var isOn: Bool { UserDefaults.standard.bool(forKey: "QPDemo") }
    static var sheet: String? { UserDefaults.standard.string(forKey: "QPSheet") }
    static var result: String? { UserDefaults.standard.string(forKey: "QPResult") }

    /// Brickell, Miami. Set the simulator's location here too.
    static let center = GeoPoint(latitude: 25.7617, longitude: -80.1918)
}
