//
//  StandingsSheet.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.26.
//

import DesignBook
import SwiftUI

/// The mid-game standings, presented as a view-only sheet over the game
/// loop: the race, then every round's points so far. Medium or large, with
/// the standard Close button (and Escape) for platforms without a
/// swipe-down gesture.
struct StandingsSheet: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(localized("game.standings.title"))
                .setDefaultStyle()
                .toolbar {
                    CloseToolbarItem { dismiss() }
                }
        }
        // The glass sheet shows through at medium height; at large the
        // system turns it opaque.
        .environment(\.showsScreenBackground, false)
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Composition
private extension StandingsSheet {
    var content: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.xl) {
                RaceStandings(scoreboard: engine.scoreboard)
                GameRecapScoreboard(record: GameRecord(state: engine.state, outcome: .endedEarly, endedAt: .now))
            }
            .paddingHorizontalDefault()
            .padding(.vertical, DesignBook.Spacing.lg)
        }
    }
}

// MARK: - Toolbar item
/// Opens the standings sheet. A symbol, as the HIG prefers for toolbar
/// items; the title still names it for VoiceOver, the pointer tooltip, and
/// toolbar customization.
struct StandingsToolbarItem: ToolbarContent {
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button(action: action) {
                Label(localized("game.standings.title"), systemImage: "list.number")
            }
            .help(localized("game.standings.title"))
            .accessibilityIdentifier("game.standings")
        }
    }
}
