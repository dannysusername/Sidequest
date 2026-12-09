import SwiftUI

/// The themed panel look used by every HUD element.
struct HUDPanel: ViewModifier {
    let style: ThemeStyle
    var padding: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .foregroundStyle(style.panelText)
            .background(style.panel, in: RoundedRectangle(cornerRadius: style.corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: style.corner, style: .continuous)
                    .strokeBorder(style.accent.opacity(0.55), lineWidth: style.corner == 0 ? 2 : 1)
            )
            .shadow(color: .black.opacity(0.3), radius: 8, y: 3)
    }
}

extension View {
    func hudPanel(_ style: ThemeStyle, padding: CGFloat = 12) -> some View {
        modifier(HUDPanel(style: style, padding: padding))
    }
}

/// Pin drawn on the map for each mission.
struct MissionMarker: View {
    let mission: Mission
    let style: ThemeStyle
    let isActive: Bool
    let isSelected: Bool

    @State private var pulse = false

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                if isActive {
                    Circle()
                        .stroke(style.accent, lineWidth: 3)
                        .frame(width: 58, height: 58)
                        .scaleEffect(pulse ? 1.25 : 0.85)
                        .opacity(pulse ? 0 : 0.9)
                }
                markerShape
                    .fill(style.accent)
                    .frame(width: 40, height: 40)
                    .overlay(markerShape.stroke(style.panelText.opacity(0.9), lineWidth: 2))
                    .shadow(color: style.accent.opacity(0.7), radius: isActive ? 10 : 4)
                Image(systemName: style.markerSymbol)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(style.panel.opacity(1))
            }
            .scaleEffect(isSelected ? 1.2 : 1)

            Text(style.text(mission.title))
                .font(style.font(11, .heavy))
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .foregroundStyle(style.panelText)
                .background(style.panel, in: RoundedRectangle(cornerRadius: min(style.corner, 6)))
                .frame(maxWidth: 140)
        }
        .animation(.spring(duration: 0.25), value: isSelected)
        .task(id: isActive) {
            pulse = false
            guard isActive else { return }
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) { pulse = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mission \(mission.title)")
        .accessibilityAddTraits(.isButton)
    }

    private var markerShape: AnyShape {
        switch style.corner {
        case 0: return AnyShape(Rectangle())
        case ..<5: return AnyShape(Diamond())
        case ..<12: return AnyShape(Circle())
        default: return AnyShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}

struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

/// The player's own marker, pointing the way the phone faces.
struct PlayerMarker: View {
    let style: ThemeStyle
    let heading: Double?

    var body: some View {
        ZStack {
            Circle()
                .fill(style.secondary.opacity(0.25))
                .frame(width: 46, height: 46)
            Circle()
                .fill(style.panel)
                .frame(width: 30, height: 30)
                .overlay(Circle().stroke(style.secondary, lineWidth: 3))
            Image(systemName: style.playerSymbol)
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(style.secondary)
                .rotationEffect(.degrees(heading ?? 0))
        }
        .accessibilityLabel("You")
    }
}

/// Filled and empty pips for difficulty.
struct DifficultyPips: View {
    let difficulty: MissionDifficulty
    let style: ThemeStyle

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { index in
                Image(systemName: index < difficulty.pips ? "bolt.fill" : "bolt")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(index < difficulty.pips ? style.accent : style.panelText.opacity(0.35))
            }
        }
        .accessibilityLabel("Difficulty \(difficulty.label)")
    }
}

/// Round themed icon button for the bottom bar.
struct HUDButton: View {
    let symbol: String
    let label: String
    let style: ThemeStyle
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: prominent ? 24 : 19, weight: .bold))
                    .frame(width: prominent ? 58 : 46, height: prominent ? 58 : 46)
                    .foregroundStyle(prominent ? style.panel : style.panelText)
                    .background(prominent ? style.accent : style.panel,
                                in: RoundedRectangle(cornerRadius: style.corner == 0 ? 0 : (prominent ? 29 : 23), style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: style.corner == 0 ? 0 : (prominent ? 29 : 23), style: .continuous)
                            .strokeBorder(style.accent.opacity(0.6), lineWidth: 1)
                    )
                Text(style.text(label))
                    .font(style.font(10, .heavy))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(style.panelText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(style.panel, in: RoundedRectangle(cornerRadius: style.corner == 0 ? 0 : 8, style: .continuous))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Distance in the user's units, e.g. "350 m" or "0.2 mi".
func distanceText(_ meters: Double) -> String {
    Measurement(value: meters, unit: UnitLength.meters)
        .formatted(.measurement(width: .abbreviated, usage: .road))
}
