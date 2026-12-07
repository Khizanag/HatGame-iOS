//
//  GameState.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.26.
//

import Foundation

/// The complete, persistable state of a single-device game. Pure data —
/// every change goes through `GameRules`.
nonisolated struct GameState: Codable, Sendable, Equatable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int = GameState.currentSchemaVersion
    var settings: Settings
    var teams: [Team]
    var words: [Word]
    var phase: Phase = .setup
    var round: GameRound = .first
    var currentTeamId: Team.ID?
    var remainingWordIds: [Word.ID] = []
    var currentWordId: Word.ID?
    /// Index into the team's `players` of its current explainer.
    var explainerIndices: [Team.ID: Int] = [:]
    /// Teams that have played at least once; their explainer only rotates.
    var lockedTeamIds: Set<Team.ID> = []
    /// Leftover seconds a team carries into its next turn after emptying the hat.
    var carryOverSeconds: [Team.ID: Int] = [:]
    /// Guessed words per round and team. Keyed by id, so renaming a team keeps its score.
    var scores: [GameRound: [Team.ID: [Word.ID]]] = [:]
    /// Words skipped per round and team; each costs `settings.skipPenalty` points.
    var skipCounts: [GameRound: [Team.ID: Int]] = [:]
    var turn: Turn?
    /// Every turn played so far, in order, for the game's history.
    var turnLog: [TurnLogEntry] = []
    /// When round one began; `nil` before the game starts.
    var startedAt: Date?

    init(settings: Settings, teams: [Team], words: [Word]) {
        self.settings = settings
        self.teams = teams
        self.words = words
    }
}

// MARK: - Nested types
// Nested rather than top-level: `GamePhase` and `GameSettings` already name
// online-play types in the Networking module.
nonisolated extension GameState {
    /// Where a single-device game is in its loop.
    enum Phase: String, Codable, Sendable {
        /// Built from setup but not started yet (also the state after a rematch).
        case setup
        /// Announcing the team that is up; its explainer is chosen or confirmed.
        case nextTeam
        /// A timed turn is in progress (possibly paused).
        case playing
        /// A turn just ended; its results are on screen.
        case turnResults
        /// The third round is over.
        case finished

        /// True while a game is underway and worth restoring after a relaunch.
        var isInProgress: Bool {
            switch self {
            case .nextTeam, .playing, .turnResults: true
            case .setup, .finished: false
            }
        }
    }

    /// Per-game settings chosen during setup.
    struct Settings: Codable, Sendable, Equatable {
        /// Full turn length, in seconds.
        var roundDuration: Int
        var isSkippingEnabled: Bool
        /// Points a team loses for each word it skips.
        var skipPenalty: Int = GameRules.defaultSkipPenalty
    }

    /// The turn in progress, or the one whose results are showing.
    struct Turn: Codable, Sendable, Equatable {
        let teamId: Team.ID
        /// Time left on the clock as of the last snapshot. The engine's live
        /// clock is authoritative while the turn runs; this is what gets persisted.
        var remaining: Duration
        var isPaused: Bool = false
        var guessedWordIds: [Word.ID] = []
        var skippedCount: Int = 0
        var endReason: PlayCompletionReason?
        /// Seconds the turn started with: a full turn, or time carried over.
        var allottedSeconds: Int?
    }

    /// A finished turn, as the history keeps it.
    struct TurnLogEntry: Codable, Sendable, Equatable {
        let round: GameRound
        let teamId: Team.ID
        let explainerId: Player.ID?
        let guessedWordIds: [Word.ID]
        let skippedCount: Int
        let endReason: PlayCompletionReason
        /// Seconds the turn ran; `nil` when the turn's length wasn't recorded.
        let secondsUsed: Int?
    }
}

// MARK: - Derived state
nonisolated extension GameState {
    var currentTeam: Team? {
        currentTeamId.flatMap(team(withId:))
    }

    var currentWord: Word? {
        currentWordId.flatMap(word(withId:))
    }

    var remainingWordCount: Int {
        remainingWordIds.count
    }

    var isFinished: Bool {
        phase == .finished
    }

    /// Words guessed in the current (or just-ended) turn, in guess order.
    var turnGuessedWords: [Word] {
        (turn?.guessedWordIds ?? []).compactMap(word(withId:))
    }

    /// Points the current (or just-ended) turn earned: its guesses less its
    /// skip penalties. Negative when skips outweigh guesses.
    var turnPoints: Int {
        guard let turn else { return 0 }
        return turn.guessedWordIds.count - turn.skippedCount * settings.skipPenalty
    }

    /// Rounds that have begun, in order — all three once the game is over.
    var startedRounds: [GameRound] {
        guard phase != .finished else { return GameRound.allCases }
        guard phase != .setup else { return [] }
        return GameRound.allCases.filter { $0.rawValue <= round.rawValue }
    }

    var scoreboard: Scoreboard {
        Scoreboard(teams: teams, scores: scores, skipCounts: skipCounts, skipPenalty: settings.skipPenalty)
    }

    /// Whether the state can be played from. A saved game that decodes but
    /// fails this (a missing team, a turn without a word) would leave the loop
    /// screen with nothing to show, so it is discarded like a corrupt file.
    var isConsistent: Bool {
        let wordIds = Set(words.map(\.id))
        let scoredIds = scores.values.flatMap(\.values).flatMap { $0 }
        let explainersValid = explainerIndices.allSatisfy { teamId, index in
            team(withId: teamId)?.players.indices.contains(index) ?? false
        }
        guard Set(remainingWordIds).isSubset(of: wordIds),
              Set(scoredIds).isSubset(of: wordIds),
              explainersValid,
              GameRules.skipPenaltyRange.contains(settings.skipPenalty)
        else { return false }
        // A game under way needs a clock and someone to explain on every team.
        guard phase == .setup || phase == .finished
                || (settings.roundDuration > 0 && teams.allSatisfy { !$0.players.isEmpty })
        else { return false }

        switch phase {
        case .setup, .finished:
            return true
        case .nextTeam:
            return currentTeam != nil && !remainingWordIds.isEmpty
        case .playing:
            guard let currentTeamId, currentTeam != nil, turn?.teamId == currentTeamId,
                  let currentWordId
            else { return false }
            return remainingWordIds.contains(currentWordId)
        case .turnResults:
            guard let currentTeamId, currentTeam != nil, let turn, turn.teamId == currentTeamId
            else { return false }
            // Only emptying the hat ends a turn with nothing left to play.
            return turn.endReason == .allWordsGuessed || !remainingWordIds.isEmpty
        }
    }

    func team(withId id: Team.ID) -> Team? {
        teams.first { $0.id == id }
    }

    func word(withId id: Word.ID) -> Word? {
        words.first { $0.id == id }
    }

    /// The player who put `word` in the hat, with their team; `nil` for a
    /// picked word, which has no author.
    func author(of word: Word) -> (player: Player, team: Team)? {
        guard let authorId = word.authorId else { return nil }
        for team in teams {
            if let player = team.players.first(where: { $0.id == authorId }) {
                return (player, team)
            }
        }
        return nil
    }

    /// Whether the team still picks its explainer by hand (it hasn't played yet).
    func canSelectExplainer(for team: Team) -> Bool {
        !lockedTeamIds.contains(team.id)
    }

    func explainerIndex(for team: Team) -> Int? {
        explainerIndices[team.id]
    }

    func explainer(for team: Team) -> Player? {
        explainerIndices[team.id].flatMap { team.players[safe: $0] }
    }

    func guessers(for team: Team) -> [Player] {
        guard let explainerIndex = explainerIndices[team.id] else {
            return Array(team.players.dropFirst())
        }
        return team.players.enumerated()
            .filter { $0.offset != explainerIndex }
            .map(\.element)
    }
}

// MARK: - Decoding
// Saves written before skip penalties existed lack their keys. Those games
// were started without a penalty, so they decode with none and keep their
// scores as they were. Saves from before the turn log decode with an empty one.
nonisolated extension GameState {
    private enum CodingKeys: String, CodingKey {
        case schemaVersion, settings, teams, words, phase, round, currentTeamId, remainingWordIds,
             currentWordId, explainerIndices, lockedTeamIds, carryOverSeconds, scores, skipCounts, turn,
             turnLog, startedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            settings: try container.decode(Settings.self, forKey: .settings),
            teams: try container.decode([Team].self, forKey: .teams),
            words: try container.decode([Word].self, forKey: .words)
        )
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        phase = try container.decode(Phase.self, forKey: .phase)
        round = try container.decode(GameRound.self, forKey: .round)
        currentTeamId = try container.decodeIfPresent(Team.ID.self, forKey: .currentTeamId)
        remainingWordIds = try container.decode([Word.ID].self, forKey: .remainingWordIds)
        currentWordId = try container.decodeIfPresent(Word.ID.self, forKey: .currentWordId)
        explainerIndices = try container.decode([Team.ID: Int].self, forKey: .explainerIndices)
        lockedTeamIds = try container.decode(Set<Team.ID>.self, forKey: .lockedTeamIds)
        carryOverSeconds = try container.decode([Team.ID: Int].self, forKey: .carryOverSeconds)
        scores = try container.decode([GameRound: [Team.ID: [Word.ID]]].self, forKey: .scores)
        skipCounts = try container.decodeIfPresent([GameRound: [Team.ID: Int]].self, forKey: .skipCounts) ?? [:]
        turn = try container.decodeIfPresent(Turn.self, forKey: .turn)
        turnLog = try container.decodeIfPresent([TurnLogEntry].self, forKey: .turnLog) ?? []
        startedAt = try container.decodeIfPresent(Date.self, forKey: .startedAt)
    }
}

nonisolated extension GameState.Settings {
    private enum CodingKeys: String, CodingKey {
        case roundDuration, isSkippingEnabled, skipPenalty
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        roundDuration = try container.decode(Int.self, forKey: .roundDuration)
        isSkippingEnabled = try container.decode(Bool.self, forKey: .isSkippingEnabled)
        skipPenalty = try container.decodeIfPresent(Int.self, forKey: .skipPenalty) ?? 0
    }
}

nonisolated extension GameState.Turn {
    private enum CodingKeys: String, CodingKey {
        case teamId, remaining, isPaused, guessedWordIds, skippedCount, endReason, allottedSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        teamId = try container.decode(Team.ID.self, forKey: .teamId)
        remaining = try container.decode(Duration.self, forKey: .remaining)
        isPaused = try container.decode(Bool.self, forKey: .isPaused)
        guessedWordIds = try container.decode([Word.ID].self, forKey: .guessedWordIds)
        skippedCount = try container.decodeIfPresent(Int.self, forKey: .skippedCount) ?? 0
        endReason = try container.decodeIfPresent(PlayCompletionReason.self, forKey: .endReason)
        allottedSeconds = try container.decodeIfPresent(Int.self, forKey: .allottedSeconds)
    }
}
