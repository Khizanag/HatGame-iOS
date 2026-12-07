//
//  SetupStep.swift
//  HatGame
//

import SwiftUI

/// Where a screen sits in setting up a game: teams, turn length, filling the
/// hat, who starts. Shown as the bar's subtitle, so whoever is setting up
/// knows how much is left before the first turn.
enum SetupStep: Int, CaseIterable {
    case teams = 1
    case timer
    case words
    case startingTeam
}

// MARK: - View
extension View {
    func setupStep(_ step: SetupStep) -> some View {
        crossPlatformNavigationSubtitle(localized("setup.step \(step.rawValue) \(SetupStep.allCases.count)"))
    }
}
