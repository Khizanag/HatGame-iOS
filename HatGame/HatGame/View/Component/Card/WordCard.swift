//
//  WordCard.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 19.05.26.
//

import DesignBook
import SwiftUI

/// The face of a word card on the turn's deck: the word, large, on the
/// brand's backdrop, lifted in the team's colour. A card being dragged or
/// thrown shows the stamp of what it is becoming. Purely visual: the deck
/// (`TurnPlayArea`) gives it its gestures and its VoiceOver actions.
struct WordCard: View {
    let word: String
    let teamTint: Color
    /// What the card is becoming, and how sure: 0 hides the stamp, 1 shows it.
    var stamp: CardExit?
    var stampOpacity: Double = 0

    var body: some View {
        ZStack {
            cardBackground
            wordText
        }
        .overlay(alignment: stamp == .skipped ? .topTrailing : .topLeading) {
            if let stamp {
                CardStamp(exit: stamp)
                    .opacity(stampOpacity)
                    .padding(DesignBook.Spacing.lg)
            }
        }
        .wordCardFrame()
    }
}

// MARK: - Subviews
private extension WordCard {
    var cardBackground: some View {
        RoundedRectangle(cornerRadius: DesignBook.Size.heroCardCornerRadius, style: .continuous)
            .fill(DesignBook.Color.Background.card)
            .overlay {
                RoundedRectangle(cornerRadius: DesignBook.Size.heroCardCornerRadius, style: .continuous)
                    .fill(DesignBook.Gradient.brandBackdrop)
            }
            .overlay {
                RoundedRectangle(cornerRadius: DesignBook.Size.heroCardCornerRadius, style: .continuous)
                    .strokeBorder(stampColor.opacity(stampOpacity), lineWidth: DesignBook.Size.strokeThick)
            }
            .shadow(.lifted(teamTint))
    }

    var wordText: some View {
        Text(word)
            .font(DesignBook.Font.displayLarge)
            .foregroundStyle(DesignBook.Color.Text.primary)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.4)
            .lineLimit(3)
            .padding(.horizontal, DesignBook.Spacing.lg)
    }

    var stampColor: Color {
        switch stamp {
        case .guessed: DesignBook.Color.Status.success
        case .skipped: DesignBook.Color.Status.warning
        case nil: .clear
        }
    }
}

// MARK: - Stamp
/// "✓ Got It" or "↪ Skip", pressed onto a card at an angle as it leaves.
private struct CardStamp: View {
    let exit: CardExit

    var body: some View {
        Label(title, systemImage: symbol)
            .font(DesignBook.Font.title3)
            .foregroundStyle(color)
            .padding(.horizontal, DesignBook.Spacing.md)
            .padding(.vertical, DesignBook.Spacing.xs)
            .overlay {
                Capsule().strokeBorder(color, lineWidth: DesignBook.Size.strokeThick)
            }
            .rotationEffect(.degrees(exit == .guessed ? -12 : 12))
            .accessibilityHidden(true)
    }

    private var title: String {
        localized(exit == .guessed ? "game.gotIt" : "game.skip")
    }

    private var symbol: String {
        exit == .guessed ? "checkmark" : "arrow.uturn.forward"
    }

    private var color: Color {
        exit == .guessed ? DesignBook.Color.Status.success : DesignBook.Color.Status.warning
    }
}

// MARK: - Card exit
/// How a word card leaves the deck.
enum CardExit: Equatable, Sendable {
    case guessed
    case skipped
}

#Preview {
    VStack(spacing: DesignBook.Spacing.lg) {
        WordCard(word: "ცხენი", teamTint: .blue)
        WordCard(word: "lighthouse", teamTint: .orange, stamp: .guessed, stampOpacity: 1)
    }
    .padding()
    .background(DesignBook.Color.Background.primary)
}

// MARK: - Word card frame
extension View {
    /// The word card's size: it fills the height the turn leaves it, between
    /// a floor and its just-wider-than-square shape. A fixed shape made the
    /// turn a little taller than a phone, so the whole screen scrolled.
    func wordCardFrame() -> some View {
        frame(
            maxWidth: DesignBook.Size.wordCardMaxWidth,
            minHeight: DesignBook.Size.wordCardMinHeight,
            maxHeight: DesignBook.Size.wordCardMaxWidth / DesignBook.Size.wordCardAspectRatio,
        )
    }
}
