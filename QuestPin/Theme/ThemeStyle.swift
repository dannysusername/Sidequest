import MapKit
import SwiftUI

/// Everything a theme changes on screen: the map style, the color grade laid over it,
/// the HUD colors and fonts, the marker shapes and the screen effects.
struct ThemeStyle {
    let id: ThemeID

    // Map
    let mapStyle: MapStyle
    let colorScheme: ColorScheme
    /// Color laid over the map to grade it. `tintBlend` controls how it mixes.
    let tint: Color
    let tintOpacity: Double
    let tintBlend: BlendMode

    // HUD
    let accent: Color
    let secondary: Color
    let panel: Color
    let panelText: Color
    let route: Color
    let zone: Color
    let fontDesign: Font.Design
    let fontWidth: Font.Width
    let corner: CGFloat
    /// Uppercase HUD text, like most action games.
    let uppercase: Bool

    // Markers
    let markerSymbol: String
    let playerSymbol: String

    // Screen effects
    let scanlines: Bool
    let grid: Bool
    let grain: Bool
    let vignette: Double

    /// Two or three colors used for the theme's swatch in the picker.
    let swatch: [Color]

    func font(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        Font.system(size: size, weight: weight, design: fontDesign).width(fontWidth)
    }

    func text(_ string: String) -> String {
        uppercase ? string.uppercased() : string
    }

    static func of(_ id: ThemeID) -> ThemeStyle {
        switch id {
        case .sunsetSyndicate:
            return ThemeStyle(
                id: id,
                mapStyle: .standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll),
                colorScheme: .dark,
                tint: Color(hex: 0xFF3EA5), tintOpacity: 0.28, tintBlend: .softLight,
                accent: Color(hex: 0xFF4FB3), secondary: Color(hex: 0x29E7E1),
                panel: Color(hex: 0x16061F).opacity(0.86), panelText: .white,
                route: Color(hex: 0xFF4FB3), zone: Color(hex: 0x29E7E1),
                fontDesign: .default, fontWidth: .condensed, corner: 4, uppercase: true,
                markerSymbol: "star.circle.fill", playerSymbol: "location.north.fill",
                scanlines: false, grid: false, grain: false, vignette: 0.55,
                swatch: [Color(hex: 0xFF7A3D), Color(hex: 0xFF3EA5), Color(hex: 0x6A1FB5)]
            )
        case .extractionOps:
            return ThemeStyle(
                id: id,
                mapStyle: .hybrid(elevation: .realistic, pointsOfInterest: .excludingAll),
                colorScheme: .dark,
                tint: Color(hex: 0x5A6150), tintOpacity: 0.35, tintBlend: .multiply,
                accent: Color(hex: 0xFF6A13), secondary: Color(hex: 0xE8E2D0),
                panel: Color(hex: 0x1B1D19).opacity(0.88), panelText: Color(hex: 0xE8E2D0),
                route: Color(hex: 0xFF6A13), zone: Color(hex: 0xFFC83D),
                fontDesign: .monospaced, fontWidth: .standard, corner: 2, uppercase: true,
                markerSymbol: "shippingbox.fill", playerSymbol: "arrowtriangle.up.fill",
                scanlines: false, grid: true, grain: true, vignette: 0.6,
                swatch: [Color(hex: 0x3B4034), Color(hex: 0x8A8C7E), Color(hex: 0xFF6A13)]
            )
        case .blockWorld:
            return ThemeStyle(
                id: id,
                mapStyle: .standard(elevation: .realistic, emphasis: .automatic, pointsOfInterest: .all),
                colorScheme: .light,
                tint: Color(hex: 0x44B4FF), tintOpacity: 0.12, tintBlend: .overlay,
                accent: Color(hex: 0x1E90FF), secondary: Color(hex: 0x3BD16F),
                panel: Color.white.opacity(0.92), panelText: Color(hex: 0x1C1C1C),
                route: Color(hex: 0x3BD16F), zone: Color(hex: 0x1E90FF),
                fontDesign: .rounded, fontWidth: .standard, corner: 14, uppercase: false,
                markerSymbol: "cube.fill", playerSymbol: "person.fill",
                scanlines: false, grid: false, grain: false, vignette: 0,
                swatch: [Color(hex: 0xFF3B30), Color(hex: 0x1E90FF), Color(hex: 0x3BD16F)]
            )
        case .stormCircle:
            return ThemeStyle(
                id: id,
                mapStyle: .standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll),
                colorScheme: .light,
                tint: Color(hex: 0x6EC6FF), tintOpacity: 0.18, tintBlend: .multiply,
                accent: Color(hex: 0xFFD400), secondary: Color(hex: 0x8B3DFF),
                panel: Color(hex: 0x1A0F3C).opacity(0.85), panelText: .white,
                route: Color(hex: 0xFFD400), zone: Color(hex: 0x8B3DFF),
                fontDesign: .rounded, fontWidth: .condensed, corner: 10, uppercase: true,
                markerSymbol: "scope", playerSymbol: "paperplane.fill",
                scanlines: false, grid: false, grain: false, vignette: 0.25,
                swatch: [Color(hex: 0x6EC6FF), Color(hex: 0x8B3DFF), Color(hex: 0xFFD400)]
            )
        case .emberRealm:
            return ThemeStyle(
                id: id,
                mapStyle: .standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll),
                colorScheme: .light,
                tint: Color(hex: 0xC8A46A), tintOpacity: 0.55, tintBlend: .multiply,
                accent: Color(hex: 0x8C1C13), secondary: Color(hex: 0xC99A2E),
                panel: Color(hex: 0xF1E2C0).opacity(0.94), panelText: Color(hex: 0x3B2614),
                route: Color(hex: 0x8C1C13), zone: Color(hex: 0xC99A2E),
                fontDesign: .serif, fontWidth: .standard, corner: 6, uppercase: false,
                markerSymbol: "flag.fill", playerSymbol: "shield.fill",
                scanlines: false, grid: false, grain: true, vignette: 0.7,
                swatch: [Color(hex: 0xF1E2C0), Color(hex: 0xC99A2E), Color(hex: 0x8C1C13)]
            )
        case .pixelQuest:
            return ThemeStyle(
                id: id,
                mapStyle: .standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll),
                colorScheme: .dark,
                tint: Color(hex: 0x39FF6A), tintOpacity: 0.35, tintBlend: .multiply,
                accent: Color(hex: 0x39FF6A), secondary: Color(hex: 0xFFE14D),
                panel: Color.black.opacity(0.88), panelText: Color(hex: 0x39FF6A),
                route: Color(hex: 0xFFE14D), zone: Color(hex: 0x39FF6A),
                fontDesign: .monospaced, fontWidth: .standard, corner: 0, uppercase: true,
                markerSymbol: "square.fill", playerSymbol: "triangle.fill",
                scanlines: true, grid: false, grain: false, vignette: 0.5,
                swatch: [Color.black, Color(hex: 0x39FF6A), Color(hex: 0xFFE14D)]
            )
        case .orbitalHUD:
            return ThemeStyle(
                id: id,
                mapStyle: .imagery(elevation: .flat),
                colorScheme: .dark,
                tint: Color(hex: 0x00D9FF), tintOpacity: 0.3, tintBlend: .multiply,
                accent: Color(hex: 0x00E5FF), secondary: Color(hex: 0xFF3D5A),
                panel: Color(hex: 0x021018).opacity(0.85), panelText: Color(hex: 0xB8F6FF),
                route: Color(hex: 0x00E5FF), zone: Color(hex: 0xFF3D5A),
                fontDesign: .monospaced, fontWidth: .standard, corner: 0, uppercase: true,
                markerSymbol: "scope", playerSymbol: "location.north.line.fill",
                scanlines: true, grid: true, grain: false, vignette: 0.45,
                swatch: [Color(hex: 0x021018), Color(hex: 0x00E5FF), Color(hex: 0xFF3D5A)]
            )
        case .dustRunner:
            return ThemeStyle(
                id: id,
                mapStyle: .imagery(elevation: .realistic),
                colorScheme: .dark,
                tint: Color(hex: 0xD9822B), tintOpacity: 0.45, tintBlend: .multiply,
                accent: Color(hex: 0xF2A541), secondary: Color(hex: 0xB33A1D),
                panel: Color(hex: 0x24170E).opacity(0.88), panelText: Color(hex: 0xF5DEB3),
                route: Color(hex: 0xF2A541), zone: Color(hex: 0xB33A1D),
                fontDesign: .default, fontWidth: .compressed, corner: 3, uppercase: true,
                markerSymbol: "flame.fill", playerSymbol: "location.north.fill",
                scanlines: false, grid: false, grain: true, vignette: 0.75,
                swatch: [Color(hex: 0x24170E), Color(hex: 0xB33A1D), Color(hex: 0xF2A541)]
            )
        }
    }
}

extension ThemeID {
    var style: ThemeStyle { ThemeStyle.of(self) }
}

extension Color {
    /// Builds a color from a 0xRRGGBB number.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension ThemeStyle {
    /// Color for buttons and switches on the plain system screens (forms and lists).
    /// A bright yellow reads poorly on a white form, so light styles with one use their second color.
    var controlTint: Color {
        colorScheme == .light && id == .stormCircle ? secondary : accent
    }
}
