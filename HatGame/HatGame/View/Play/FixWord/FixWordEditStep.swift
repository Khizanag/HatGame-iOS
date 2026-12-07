//
//  FixWordEditStep.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The author's step: the word as it is on the card, and a field holding it
/// to change. The sheet checks the new word on Save or Return and shows
/// why it was refused under the field.
struct FixWordEditStep: View {
    let word: Word
    @Binding var text: String
    let problem: GameRules.WordFixProblem?
    /// Who gets the phone back after saving; `nil` when it never left them.
    let returnName: String?
    let onSubmit: () -> Void

    @FocusState private var isFieldFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DesignBook.Spacing.lg) {
                currentWordCard
                field
                if let returnName {
                    Label(localized("fixWord.edit.giveBack \(returnName)"), systemImage: "arrow.uturn.backward")
                        .font(DesignBook.Font.subheadline)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                }
            }
            .paddingHorizontalDefault()
            .padding(.vertical, DesignBook.Spacing.lg)
        }
        .dismissesKeyboardInteractively()
        .task {
            // After the step's push, so the keyboard doesn't fight the transition.
            try? await Task.sleep(for: .milliseconds(350))
            isFieldFocused = true
        }
    }
}

// MARK: - Composition
private extension FixWordEditStep {
    var currentWordCard: some View {
        VStack(alignment: .leading, spacing: DesignBook.Spacing.sm) {
            Text(localized("fixWord.edit.current"))
                .font(DesignBook.Font.headline)
                .foregroundStyle(DesignBook.Color.Text.secondary)
            GameCard {
                Text(word.text)
                    .font(DesignBook.Font.displaySmall)
                    .foregroundStyle(DesignBook.Color.Text.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("fixWord.currentWord")
            }
        }
        .accessibilityElement(children: .combine)
    }

    var field: some View {
        VStack(alignment: .leading, spacing: DesignBook.Spacing.sm) {
            TextField(localized("fixWord.edit.placeholder"), text: $text)
                .focused($isFieldFocused)
                .accessibilityIdentifier("fixWord.field")
                .hatFieldStyle(
                    label: localized("fixWord.edit.field"),
                    submitLabel: .done,
                    disablesAutocorrection: true,
                    capitalization: .words
                ) { isFieldFocused = true }
                .onSubmit {
                    onSubmit()
                    // A refused word stays in the field, ready to fix.
                    isFieldFocused = true
                }
            if let problem {
                Label(problem.message, systemImage: "exclamationmark.circle.fill")
                    .font(DesignBook.Font.subheadline)
                    .foregroundStyle(DesignBook.Color.Status.error)
                    .transition(.opacity)
                    .accessibilityIdentifier("fixWord.problem")
            }
        }
    }
}
