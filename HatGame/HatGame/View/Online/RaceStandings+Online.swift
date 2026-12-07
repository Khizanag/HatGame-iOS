//
//  RaceStandings+Online.swift
//  HatGame
//

import Networking
import SwiftUI

// MARK: - From a multiplayer room
extension RaceStandings {
    /// Every team's total in the room. `highlightedTeamId` marks the team
    /// that just played; `gainedIn` shows what each team scored in that round.
    init(
        teams: [OnlineTeam],
        state: OnlineGameState?,
        highlightedTeamId: String? = nil,
        gainedIn round: OnlineGameRound? = nil
    ) {
        self.init(entries: teams.map { team in
            Entry(
                id: team.id,
                name: team.name,
                color: team.color,
                total: state?.getTotalScore(for: team.id) ?? 0,
                gained: round.flatMap { state?.getScore(for: team.id, in: $0) },
                isHighlighted: team.id == highlightedTeamId
            )
        })
    }
}
