//
//  GameRules+WordFix.swift
//  HatGame
//

import Foundation

/// Changing the word on the card mid-turn, for a typo or a word that doesn't
/// suit the players (`docs/turn.md`, "Changing a word"). Everyone agrees to
/// the change first and the word's author types it; the rules only check
/// the new text and put it in place.
nonisolated extension GameRules {
    /// Why a new text can't replace the word on the card.
    enum WordFixProblem: Equatable, Sendable {
        /// Nothing but spaces.
        case empty
        /// Exactly the word it is meant to replace.
        case unchanged
        /// Another word of this game, compared as setup compares words.
        case duplicate
    }

    /// What stops `text` from replacing the current word, or `nil` if it can.
    /// A change of case alone ("apple" to "Apple") counts as a change.
    static func problem(fixingCurrentWordTo text: String, in state: GameState) -> WordFixProblem? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        guard let word = state.currentWord, trimmed != word.text else { return .unchanged }
        let key = WordEntryRules.normalized(trimmed)
        let isTaken = state.words.contains { $0.id != word.id && WordEntryRules.normalized($0.text) == key }
        return isTaken ? .duplicate : nil
    }

    /// Whether the word on the card can be changed now: only while its turn
    /// is paused, so the clock never runs while the phone is passed around.
    static func canFixCurrentWord(_ state: GameState) -> Bool {
        state.phase == .playing && state.turn?.isPaused == true && state.currentWord != nil
    }

    /// Puts `text` on the current word. The word keeps its id and author, so
    /// it stays in the hat, on the card, and in every later round.
    static func fixCurrentWord(_ state: GameState, to text: String) -> GameState {
        guard canFixCurrentWord(state),
              problem(fixingCurrentWordTo: text, in: state) == nil,
              let index = state.words.firstIndex(where: { $0.id == state.currentWordId })
        else { return state }

        var next = state
        let word = state.words[index]
        next.words[index] = Word(
            id: word.id,
            text: text.trimmingCharacters(in: .whitespacesAndNewlines),
            authorId: word.authorId
        )
        return next
    }
}
