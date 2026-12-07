//
//  GameHighlights.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// A played game's standout numbers as tiles: who explained the most, the
/// best turn, the words guessed, and the skips (or the turns, with skipping
/// off). One look for the end of a game and its recap (constitution
/// article 30).
struct GameHighlights: View {
    let record: GameRecord

    var body: some View {
        StatTileGrid(items: highlights) { highlight in
            StatTile(
                value: highlight.value,
                caption: highlight.caption,
                detail: highlight.detail,
                accent: highlight.accent
            )
        }
    }
}

// MARK: - Content
private extension GameHighlights {
    struct Highlight: Identifiable {
        let id: String
        let value: String
        let caption: String
        var detail: String?
        var accent: Color?
    }

    var highlights: [Highlight] {
        var items: [Highlight] = []
        if let best = record.bestExplainer {
            let team = record.team(withId: best.teamId)
            let words = localized("recap.words.count \(best.words)")
            items.append(Highlight(
                id: "explainer",
                value: best.name,
                caption: localized("recap.bestExplainer"),
                detail: [words, team?.name].compactMap { $0 }.joined(separator: " · "),
                accent: team?.color.color
            ))
        }
        if let turn = record.bestTurn {
            let team = record.team(withId: turn.teamId)
            let who = [turn.explainer, team?.name].compactMap { $0 }.joined(separator: " · ")
            items.append(Highlight(
                id: "turn",
                value: localized("recap.words.count \(turn.words.count)"),
                caption: localized("recap.bestTurn"),
                detail: localized("recap.bestTurn.detail \(who) \(turn.round)"),
                accent: team?.color.color
            ))
        }
        items.append(Highlight(id: "words", value: "\(record.wordsGuessed)", caption: localized("recap.wordsGuessed")))
        items.append(
            record.settings.isSkippingEnabled
                ? Highlight(id: "skips", value: "\(record.skips)", caption: localized("recap.skips"))
                : Highlight(id: "turns", value: "\(record.turns.count)", caption: localized("recap.turnsPlayed"))
        )
        return items
    }
}
