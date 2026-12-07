//
//  GameRound.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.25.
//

import SwiftUI

nonisolated enum GameRound: Int, Codable, CaseIterable, Hashable, Sendable {
    case first = 1
    case second = 2
    case third = 3

    /// The round after this one, or `nil` after the last round.
    var next: GameRound? {
        GameRound(rawValue: rawValue + 1)
    }

    /// The round's rule in one line, as the Rules page states it.
    @MainActor
    var description: String {
        localized(rules.rule)
    }

    /// "Round 2".
    @MainActor
    var title: String {
        String(format: localized("gameRound.title"), rawValue)
    }

    /// What the round is called: Describe, One Word, Pantomime.
    @MainActor
    var name: String {
        switch self {
        case .first: localized("round.first.name")
        case .second: localized("round.second.name")
        case .third: localized("round.third.name")
        }
    }

    /// The round's glyph, the same on the Rules page, the round's intro, and
    /// every scoreboard (constitution article 30).
    @MainActor
    var symbol: String {
        rules.systemImage
    }

    /// The round as the Rules page explains it: its example and what it
    /// allows and forbids.
    @MainActor
    var rules: RulesContent.Round {
        RulesContent.rounds[rawValue - 1]
    }
}
