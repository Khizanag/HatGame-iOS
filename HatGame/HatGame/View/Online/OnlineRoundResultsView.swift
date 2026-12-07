//
//  OnlineRoundResultsView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 22.12.24.
//

import DesignBook
import Navigation
import Networking
import SwiftUI

struct OnlineRoundResultsView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(RoomManager.self) private var roomManager
    @Environment(GameSyncManager.self) private var gameSyncManager

    @State private var isLoading: Bool = false
    @State private var hasCelebrated: Bool = false
    @State private var error: Error?

    private var room: GameRoom? { roomManager.room }
    private var gameState: OnlineGameState? { room?.gameState }
    private var teams: [OnlineTeam] { room?.teams ?? [] }

    private var currentRound: OnlineGameRound { gameState?.currentRound ?? .first }
    /// On the round-results screen `currentRound` is the round that just ended.
    private var nextRound: OnlineGameRound? { currentRound.next }

    var body: some View {
        content
            .setDefaultStyle()
            .overlay {
                if hasCelebrated {
                    ConfettiView(isActive: true).ignoresSafeArea().allowsHitTesting(false)
                }
            }
            .task {
                try? await Task.sleep(for: DesignBook.Motion.celebrationDelay)
                guard !Task.isCancelled else { return }
                hasCelebrated = true
            }
            .errorAlert($error, title: localized("error.title.continue"), retry: advance)
    }
}

// MARK: - Composition
private extension OnlineRoundResultsView {
    var content: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.xl) {
                header
                standings
                if let nextRound { nextRoundCard(nextRound) }
            }
            .paddingHorizontalDefault()
            .padding(.bottom, DesignBook.Spacing.xxl)
        }
        .actionBar {
            actionSection
                .paddingHorizontalDefault()
                .padding(.bottom, DesignBook.Spacing.sm)
        }
    }

    var header: some View {
        VStack(spacing: DesignBook.Spacing.md) {
            if let nextRound {
                RoundSteps(current: nextRound.gameRound)
            }
            Image(systemName: "flag.checkered")
                .font(DesignBook.IconFont.emoji)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .symbolEffect(.bounce, options: .nonRepeating, value: hasCelebrated)
                .decorativeHeroSizing()
                .accessibilityHidden(true)
            VStack(spacing: DesignBook.Spacing.xs) {
                Text(localized("game.turnResults.roundComplete \(currentRound.gameRound.rawValue)"))
                    .font(DesignBook.Font.displayMedium)
                    .foregroundStyle(DesignBook.Color.Text.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                Text(currentRound.gameRound.name)
                    .font(DesignBook.Font.title3)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, DesignBook.Spacing.lg)
    }

    var standings: some View {
        section(localized("game.turnResults.afterRound \(currentRound.gameRound.rawValue)")) {
            RaceStandings(teams: teams, state: gameState, gainedIn: currentRound)
        }
    }

    func nextRoundCard(_ round: OnlineGameRound) -> some View {
        section(localized("onlineRoundResults.nextRound")) {
            RoundRuleCard(round: round.gameRound.rules)
        }
    }

    func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignBook.Spacing.md) {
            Text(title)
                .font(DesignBook.Font.title3)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    @ViewBuilder
    var actionSection: some View {
        if roomManager.canActAsHost {
            PrimaryButton(
                title: nextRound == nil
                    ? localized("onlineRoundResults.finish")
                    : localized("onlineRoundResults.startNextRound"),
                icon: "play.fill"
            ) {
                advance()
            }
            .disabled(isLoading)
        } else {
            VStack(spacing: DesignBook.Spacing.sm) {
                Text(localized("onlineRoundResults.waitingForHost"))
                    .font(DesignBook.Font.body)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
                    .multilineTextAlignment(.center)
                ProgressView()
            }
        }
    }
}

// MARK: - Actions
private extension OnlineRoundResultsView {
    func advance() {
        guard !isLoading, let room, let playerId = roomManager.currentPlayerId else { return }
        isLoading = true
        Task {
            do {
                try await gameSyncManager.perform(.advanceAfterRoundResults, room: room, playerId: playerId)
            } catch {
                self.error = error
            }
            isLoading = false
        }
    }
}
