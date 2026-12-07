//
//  TurnPlayArea.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The explainer's half of a turn: the word deck and Skip and Got It under
/// it, one control on every device (constitution article 30).
///
/// The deck is played like cards: drag the word right for Got It or left to
/// skip it, or use the buttons, which stay for anyone who doesn't drag. A
/// played card flies off stamped with what it became while the next one
/// rises from the hat; under Reduce Motion cards cross-fade instead.
struct TurnPlayArea: View {
    /// The word on top of the deck; `nil` before the first one arrives.
    let word: DeckWord?
    let tint: Color
    /// Skipping in this game; `nil` when it is turned off.
    let skip: SkipOption?
    /// False while the turn is paused or a move is on its way to the room.
    let isEnabled: Bool
    let onGuessed: () -> Void
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var drag: CGSize = .zero
    @State private var thrownCards: [ThrownCard] = []
    /// The word just played, kept off the deck until the next one arrives:
    /// an online move takes a moment to reach the room and come back.
    @State private var playedWordId: String?

    private var canGuess: Bool { isEnabled && word != nil }
    private var canSkip: Bool { isEnabled && word != nil && skip?.isEnabled == true }

    var body: some View {
        VStack(spacing: DesignBook.Spacing.lg) {
            deck
            actionButtons
        }
    }
}

// MARK: - Deck
private extension TurnPlayArea {
    var deck: some View {
        ZStack {
            if let word, word.id != playedWordId {
                liveCard(word)
                    .id(word.id)
                    .transition(arrival)
            } else {
                RoundedRectangle(cornerRadius: DesignBook.Size.heroCardCornerRadius, style: .continuous)
                    .fill(DesignBook.Color.Background.card)
                    .wordCardFrame()
                    .opacity(DesignBook.Opacity.disabled)
                    .accessibilityHidden(true)
            }
            ForEach(thrownCards) { card in
                ThrownCardView(card: card, tint: tint)
            }
        }
        .zIndex(1)
        .onChange(of: word?.id) {
            playedWordId = nil
        }
    }

    func liveCard(_ word: DeckWord) -> some View {
        WordCard(word: word.text, teamTint: tint, stamp: dragExit, stampOpacity: stampOpacity)
            .offset(x: drag.width, y: drag.height * 0.25)
            .rotationEffect(.degrees(Double(drag.width * DesignBook.Size.cardTiltPerPoint)))
            .contentShape(.rect(cornerRadius: DesignBook.Size.heroCardCornerRadius))
            .gesture(dragGesture, isEnabled: isEnabled)
            // Scoring is never the default (double-tap) action: Got It and
            // Skip are named actions, so a stray double-tap can't score a word.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(localized("game.card.accessibility.word \(word.text)")))
            .accessibilityHint(Text(localized("game.card.accessibility.hint")))
            .accessibilityActions {
                if canGuess {
                    Button(localized("game.gotIt")) { play(.guessed) }
                }
                if canSkip {
                    Button(localized("game.skip")) { play(.skipped) }
                }
            }
    }

    /// The next card rises out of the hat; the card it replaces has already
    /// been handed to a thrown card, so it leaves without a transition.
    var arrival: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .scale(scale: 0.84).combined(with: .offset(y: 36)).combined(with: .opacity),
            removal: .identity
        )
    }

    var dragExit: CardExit? {
        if drag.width > 0 { return .guessed }
        if drag.width < 0, canSkip { return .skipped }
        return nil
    }

    var stampOpacity: Double {
        min(1, abs(drag.width) / DesignBook.Size.cardThrowDistance)
    }

    var dragGesture: some Gesture {
        DragGesture(minimumDistance: DesignBook.Spacing.md)
            .onChanged { value in
                var width = value.translation.width
                // A way the card can't go only gives a little, like a rubber band.
                if width < 0, !canSkip { width /= 5 }
                drag = CGSize(width: width, height: value.translation.height)
            }
            .onEnded { value in
                let throwDistance = DesignBook.Size.cardThrowDistance
                let flick = value.predictedEndTranslation.width
                if drag.width > throwDistance || (flick > throwDistance * 2 && drag.width > 0) {
                    play(.guessed)
                } else if canSkip, drag.width < -throwDistance || (flick < -throwDistance * 2 && drag.width < 0) {
                    play(.skipped)
                } else {
                    withAnimation(DesignBook.Motion.cardSettle) { drag = .zero }
                }
            }
    }
}

// MARK: - Buttons
private extension TurnPlayArea {
    /// Side by side normally; stacked at accessibility sizes, where two
    /// half-width buttons would truncate their labels. One glass container,
    /// so the pair reads as one control group.
    var actionButtons: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: DesignBook.Spacing.sm))
            : AnyLayout(HStackLayout(spacing: DesignBook.Spacing.md))
        return GlassContainer(spacing: DesignBook.Spacing.md) {
            layout {
                if let skip {
                    skipButton(skip)
                }
                gotItButton
            }
        }
    }

    func skipButton(_ skip: SkipOption) -> some View {
        Button {
            play(.skipped)
        } label: {
            Label(SkipPenaltyRow.skipTitle(penalty: skip.penalty), systemImage: "arrow.uturn.forward")
                .font(DesignBook.Font.title3)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignBook.Spacing.sm)
        }
        .glassButtonStyle()
        .tint(DesignBook.Color.Status.warning)
        .disabled(!canSkip)
        .keyboardShortcut(.leftArrow, modifiers: [])
        .accessibilityLabel(Text(SkipPenaltyRow.skipAccessibilityLabel(penalty: skip.penalty)))
        .accessibilityIdentifier("game.skip")
    }

    var gotItButton: some View {
        Button {
            play(.guessed)
        } label: {
            Label(localized("game.gotIt"), systemImage: "checkmark.circle.fill")
                .font(DesignBook.Font.title3)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignBook.Spacing.sm)
        }
        .glassProminentButtonStyle()
        .tint(DesignBook.Color.Status.successFill)
        .disabled(!canGuess)
        .keyboardShortcut(.rightArrow, modifiers: [])
        .accessibilityIdentifier("game.gotIt")
    }
}

// MARK: - Playing a card
private extension TurnPlayArea {
    /// Throws the top card the way it went, from wherever the drag left it,
    /// then hands the move to the turn. One transaction, so the thrown card
    /// and the next card appear in the same frame.
    func play(_ exit: CardExit) {
        guard let word, exit == .guessed ? canGuess : canSkip else { return }
        if !reduceMotion {
            let card = ThrownCard(word: word, exit: exit, start: drag)
            thrownCards.append(card)
            Task {
                try? await Task.sleep(for: DesignBook.Motion.cardFlingHold)
                thrownCards.removeAll { $0.id == card.id }
            }
        }
        drag = .zero
        playedWordId = word.id
        Task {
            // A move the room never took puts its word back on the deck.
            try? await Task.sleep(for: DesignBook.Motion.confirmationHold)
            if playedWordId == word.id { playedWordId = nil }
        }
        switch exit {
        case .guessed: onGuessed()
        case .skipped: onSkip()
        }
    }
}

// MARK: - Thrown card
/// A played card on its way off the deck: drawn once, never interactive.
private struct ThrownCardView: View {
    let card: ThrownCard
    let tint: Color

    @State private var isGone = false

    var body: some View {
        WordCard(word: card.word.text, teamTint: tint, stamp: card.exit, stampOpacity: 1)
            .offset(isGone ? target : CGSize(width: card.start.width, height: card.start.height * 0.25))
            .rotationEffect(.degrees(isGone ? targetTilt : Double(card.start.width * DesignBook.Size.cardTiltPerPoint)))
            .opacity(isGone ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(DesignBook.Motion.cardFling) { isGone = true }
            }
    }

    private var target: CGSize {
        let distance = DesignBook.Size.wordCardMaxWidth * 1.2
        return card.exit == .guessed
            ? CGSize(width: distance, height: -DesignBook.Size.cardThrowDistance)
            : CGSize(width: -distance, height: DesignBook.Size.cardThrowDistance / 3)
    }

    private var targetTilt: Double {
        card.exit == .guessed ? 24 : -18
    }
}

// MARK: - Models
/// A word as the deck shows it; its id keeps a card the same card across updates.
struct DeckWord: Equatable, Sendable {
    let id: String
    let text: String
}

/// Whether skipping is on in this game, what it costs, and whether it can
/// happen now (the last word in the hat can't be skipped).
struct SkipOption: Equatable, Sendable {
    let penalty: Int
    let isEnabled: Bool
}

private struct ThrownCard: Identifiable {
    let id = UUID()
    let word: DeckWord
    let exit: CardExit
    let start: CGSize
}
