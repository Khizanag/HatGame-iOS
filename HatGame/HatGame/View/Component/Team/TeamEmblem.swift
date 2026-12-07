//
//  TeamEmblem.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// A person as a disc in their team's colour with their initial in it: who
/// the phone goes to next, or who wrote a word. Decorative; the name next
/// to it is what VoiceOver reads.
struct TeamEmblem: View {
    let name: String
    let color: Color
    var diameter: CGFloat = DesignBook.Size.heroEmblem
    var font: Font = DesignBook.Font.displayLarge

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(DesignBook.Opacity.tint))
            Circle()
                .strokeBorder(color.opacity(DesignBook.Opacity.disabled), lineWidth: DesignBook.Size.strokeThick)
            Text(verbatim: initial)
                .font(font)
                .foregroundStyle(DesignBook.Color.teamText(for: color))
                .contentTransition(.interpolate)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

// MARK: - Initial
private extension TeamEmblem {
    var initial: String {
        name.first.map { String($0).uppercased() } ?? ""
    }
}

// MARK: - Preview
#Preview {
    HStack(spacing: DesignBook.Spacing.lg) {
        TeamEmblem(name: "Ann", color: .blue)
        TeamEmblem(name: "Ben", color: .orange, diameter: 56, font: DesignBook.Font.title1)
    }
    .padding()
}
