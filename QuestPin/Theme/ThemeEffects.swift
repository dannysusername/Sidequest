import SwiftUI

/// Screen effects drawn over the map: color grade, vignette, scanlines, grid and film grain.
/// None of it takes touches, so the map underneath stays fully usable.
struct ThemeEffectsView: View {
    let style: ThemeStyle

    var body: some View {
        ZStack {
            style.tint
                .opacity(style.tintOpacity)
                .blendMode(style.tintBlend)

            if style.grid { GridLines(color: style.accent.opacity(0.12), spacing: 44) }
            if style.scanlines { Scanlines(color: .black.opacity(0.22)) }
            if style.grain { Grain(color: style.panelText.opacity(0.06)) }

            if style.vignette > 0 {
                RadialGradient(
                    colors: [.clear, .black.opacity(style.vignette)],
                    center: .center,
                    startRadius: 180,
                    endRadius: 620
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct Scanlines: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            var y: CGFloat = 0
            while y < size.height {
                context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(color))
                y += 3
            }
        }
    }
}

private struct GridLines: View {
    let color: Color
    let spacing: CGFloat

    var body: some View {
        Canvas { context, size in
            var path = Path()
            var x: CGFloat = 0
            while x < size.width {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                x += spacing
            }
            var y: CGFloat = 0
            while y < size.height {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                y += spacing
            }
            context.stroke(path, with: .color(color), lineWidth: 0.5)
        }
    }
}

/// Static film grain. Uses a fixed pseudo-random sequence so it doesn't flicker.
private struct Grain: View {
    let color: Color

    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func next() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 33) / CGFloat(UInt32.max >> 1)
            }
            let count = Int(size.width * size.height / 90)
            for _ in 0..<count {
                let rect = CGRect(x: next() * size.width, y: next() * size.height, width: 1.2, height: 1.2)
                context.fill(Path(rect), with: .color(color))
            }
        }
    }
}
