//
//  FixWordSheet.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// Changing the word on the card over a paused turn (`docs/turn.md`,
/// "Changing a word"): everyone agrees to it, the phone goes to the word's
/// author, and the author types the new word. Saving puts it in the hat
/// with a sound; the turn stays paused until the explainer has the phone
/// back and continues.
struct FixWordSheet: View {
    @Environment(GameManager.self) private var gameManager
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step = Step.agree
    @State private var text = ""
    @State private var problem: GameRules.WordFixProblem?
    @State private var refusedSaves = 0
    @State private var isDiscardConfirmationPresented = false

    var body: some View {
        NavigationStack {
            stepContent
                .navigationTitle(localized("fixWord.title"))
                .inlineNavigationTitle()
                .setDefaultStyle()
                .toolbar { toolbar }
                .confirmationDialog(
                    localized("common.discardChanges"),
                    isPresented: $isDiscardConfirmationPresented,
                    titleVisibility: .hidden
                ) {
                    Button(localized("common.discardChanges"), role: .destructive) { dismiss() }
                    Button(localized("common.keepEditing"), role: .cancel) {}
                }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(hasChanges)
        .animation(reduceMotion ? nil : DesignBook.Motion.smooth, value: step)
        .haptic(.error, trigger: refusedSaves)
        .onChange(of: GameRules.canFixCurrentWord(engine.state)) { _, canFix in
            if !canFix { dismiss() }
        }
    }
}

// MARK: - Steps
extension FixWordSheet {
    enum Step: Hashable {
        /// Everyone playing agrees to change the word.
        case agree
        /// The phone goes to the word's author.
        case handOff
        /// The author types the new word.
        case edit
    }
}

// MARK: - Composition
private extension FixWordSheet {
    @ViewBuilder
    var stepContent: some View {
        switch step {
        case .agree:
            FixWordAgreeStep(author: author, isAuthorExplaining: !needsHandOff, onAgree: agree)
                .transition(stepTransition)
        case .handOff:
            if let author {
                FixWordHandOffStep(player: author.player, team: author.team) { open(.edit) }
                    .transition(stepTransition)
            }
        case .edit:
            if let word {
                FixWordEditStep(
                    word: word,
                    text: $text,
                    problem: problem,
                    returnName: needsHandOff ? explainer?.name : nil,
                    onSubmit: save
                )
                .transition(stepTransition)
            }
        }
    }

    @ToolbarContentBuilder
    var toolbar: some ToolbarContent {
        CloseToolbarItem(action: close)
        if step == .edit {
            ConfirmToolbarItem(title: localized("fixWord.edit.save"), canConfirm: canSave, action: save)
        }
    }

    var stepTransition: AnyTransition {
        reduceMotion ? .opacity : .push(from: .trailing)
    }
}

// MARK: - State
private extension FixWordSheet {
    var word: Word? {
        engine.state.currentWord
    }

    var author: (player: Player, team: Team)? {
        word.flatMap(engine.state.author(of:))
    }

    var explainer: Player? {
        engine.state.currentTeam.flatMap(engine.state.explainer(for:))
    }

    /// The word's author is someone other than the explainer holding the
    /// phone. A picked word has no author: the explainer changes it.
    var needsHandOff: Bool {
        guard let author else { return false }
        return author.player.id != explainer?.id
    }

    var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool {
        !trimmedText.isEmpty && trimmedText != word?.text
    }

    var hasChanges: Bool {
        step == .edit && trimmedText != word?.text
    }
}

// MARK: - Actions
private extension FixWordSheet {
    func agree() {
        open(needsHandOff ? .handOff : .edit)
    }

    func open(_ next: Step) {
        if next == .edit {
            text = word?.text ?? ""
            problem = nil
        }
        step = next
    }

    func close() {
        if hasChanges {
            isDiscardConfirmationPresented = true
        } else {
            dismiss()
        }
    }

    /// Checked on Save or Return, not per keystroke; a refusal says why on
    /// screen, to VoiceOver, and by feel.
    func save() {
        if let refusal = GameRules.problem(fixingCurrentWordTo: text, in: engine.state) {
            withAnimation(reduceMotion ? nil : DesignBook.Motion.standard) {
                problem = refusal
            }
            refusedSaves += 1
            AccessibilityNotification.Announcement(refusal.message).post()
            return
        }
        gameManager.fixCurrentWord(to: text)
        AccessibilityNotification.Announcement(localized("fixWord.changed")).post()
        dismiss()
    }
}

// MARK: - Problem messages
extension GameRules.WordFixProblem {
    var message: String {
        switch self {
        case .empty: localized("fixWord.problem.empty")
        case .unchanged: localized("fixWord.problem.unchanged")
        case .duplicate: localized("fixWord.problem.duplicate")
        }
    }
}
