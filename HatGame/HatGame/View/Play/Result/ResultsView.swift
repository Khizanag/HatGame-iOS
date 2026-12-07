//
//  ResultsView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import DesignBook
import Navigation
import SwiftUI

/// Game Over for a pass-and-play game: the shared finale, then a rematch
/// with the same words or a fresh hat.
struct ResultsView: View {
    @Environment(GameManager.self) private var gameManager
    @Environment(GameEngine.self) private var engine
    @Environment(Navigator.self) private var navigator
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GameFinale(record: GameRecord(state: engine.state, outcome: .finished, endedAt: .now)) {
            actions
        }
        .navigationTitle(localized("game.results.gameOverTitle"))
        .setDefaultStyle()
    }
}

// MARK: - Actions
private extension ResultsView {
    var actions: some View {
        VStack(spacing: DesignBook.Spacing.sm) {
            SecondaryButton(title: localized("game.results.newWords"), icon: "text.bubble.fill") {
                handleNewWords()
            }
            .accessibilityIdentifier("results.newWords")
            VStack(spacing: DesignBook.Spacing.xs) {
                PrimaryButton(title: localized("game.results.playAgain"), icon: "arrow.counterclockwise.circle.fill") {
                    handlePlayAgain()
                }
                .keyboardShortcut(.defaultAction)
                .accessibilityHint(Text(localized("game.results.playAgain.note")))
                .accessibilityIdentifier("results.playAgain")
                // At accessibility sizes the bar keeps to its buttons (article 15);
                // the hint still reads the note.
                if !dynamicTypeSize.isAccessibilitySize {
                    Text(localized("game.results.playAgain.note"))
                        .font(DesignBook.Font.footnote)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// Same teams and words, scores reset; back to choosing who starts.
    func handlePlayAgain() {
        gameManager.rematch()
        navigator.dismissToRoot()
        navigator.push(.randomization)
    }

    /// Same teams, an empty hat; back to Fill the Hat to collect new words.
    func handleNewWords() {
        gameManager.startOverWithNewWords()
        navigator.dismissToRoot()
        navigator.push(.wordSource)
    }
}

// MARK: - Preview
#Preview {
    NavigationStack {
        ResultsView()
    }
    .environment(Navigator())
    .environment(GameManager())
    .environment(GameManager().engine)
}
