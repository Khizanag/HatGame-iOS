//
//  GamePausedOverlay.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 19.05.26.
//

import DesignBook
import SwiftUI

/// Full-screen blur that appears while the game timer is paused, hiding the
/// word. Besides Continue it offers Change Word, and once a word has been
/// changed it says so, since the new word stays hidden until the turn goes on.
/// Honors Reduce Transparency by swapping the material for an opaque background.
struct GamePausedOverlay: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Set after the word on the card was changed during this pause.
    var changeNote: String?
    let onResume: () -> Void
    /// `nil` when there is no word to change.
    var onChangeWord: (() -> Void)?

    var body: some View {
        ZStack {
            backdrop

            VStack(spacing: DesignBook.Spacing.xl) {
                Image(systemName: "pause.circle.fill")
                    .font(DesignBook.IconFont.emoji)
                    .foregroundStyle(DesignBook.Color.Text.primary)
                    .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)

                Text(localized("game.paused.title"))
                    .font(DesignBook.Font.displayLarge)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(DesignBook.Color.Text.primary)

                if let changeNote {
                    Callout(tone: .info, systemImage: "checkmark.circle.fill", message: changeNote)
                        .frame(maxWidth: noteWidth)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                        .accessibilityIdentifier("game.paused.changeNote")
                }

                VStack(spacing: DesignBook.Spacing.sm) {
                    PrimaryButton(title: localized("common.buttons.continue"), icon: "play.fill") {
                        onResume()
                    }
                    .keyboardShortcut(.defaultAction)

                    if let onChangeWord {
                        SecondaryButton(
                            title: localized("game.paused.changeWord"),
                            icon: "pencil.line",
                            action: onChangeWord
                        )
                            .accessibilityHint(Text(localized("game.paused.changeWord.hint")))
                            .accessibilityIdentifier("game.paused.changeWord")
                    }
                }
                // At accessibility sizes the buttons take the width their words need.
                .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : DesignBook.Size.pauseButtonWidth)
            }
            .paddingHorizontalDefault()
        }
    }
}

// MARK: - Subviews
private extension GamePausedOverlay {
    var noteWidth: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? .infinity : DesignBook.Size.pauseNoteWidth
    }

    @ViewBuilder
    var backdrop: some View {
        if reduceTransparency {
            Rectangle()
                .fill(DesignBook.Color.Background.primary)
                .ignoresSafeArea()
        } else {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
        }
    }
}
