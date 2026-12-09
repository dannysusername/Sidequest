import SwiftUI
import UIKit

/// Grid of map themes. Picking one changes the map behind the sheet right away.
struct ThemePickerView: View {
    @Binding var selection: ThemeID
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ThemeID.allCases) { theme in
                        ThemeCard(style: theme.style, isSelected: theme == selection)
                            .onTapGesture {
                                withAnimation(.easeInOut(duration: 0.25)) { selection = theme }
                            }
                    }
                }
                .padding()
            }
            .navigationTitle("Map Style")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    }
}

private struct ThemeCard: View {
    let style: ThemeStyle
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: style.swatch, startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(height: 86)
                Image(systemName: style.markerSymbol)
                    .font(.system(size: 26, weight: .black))
                    .foregroundStyle(style.panelText)
                    .padding(10)
                    .shadow(radius: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: max(style.corner, 4)))

            Text(style.text(style.id.name))
                .font(style.font(16, .black))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(style.id.genre)
                .font(.caption.weight(.semibold))
                .foregroundStyle(style.accent)
            Text(style.id.tagline)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3, reservesSpace: true)
        }
        .padding(10)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isSelected ? style.accent : .clear, lineWidth: 3)
        )
        .overlay(alignment: .topTrailing) {
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.white, style.accent)
                    .padding(6)
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
