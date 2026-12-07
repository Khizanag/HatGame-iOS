//
//  GameManager.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import Observation
import SwiftUI

/// The single-device game the setup and play screens share: the editable
/// `configuration` during setup, and the `engine` that runs the game once it
/// starts. All game rules live in `GameRules`; this type only wires setup
/// into the engine.
@Observable
final class GameManager {
    var configuration: GameConfiguration
    let engine: GameEngine

    init(
        configuration: GameConfiguration = GameConfiguration(),
        store: any GameStore = FileGameStore.shared,
        sound: (any SoundPlaying)? = nil,
        clock: any Clock<Duration> = ContinuousClock(),
        generator: any RandomNumberGenerator = SystemRandomNumberGenerator(),
        recorder: (any GameRecording)? = nil
    ) {
        self.configuration = configuration
        engine = GameEngine(
            state: configuration.makeGameState(),
            clock: clock,
            generator: generator,
            store: store,
            sound: sound ?? SoundPlayer.shared,
            recorder: recorder
        )
    }

    /// Resumes a saved game; the engine comes back paused if it was mid-turn.
    init(
        restoring state: GameState,
        defaults: GameDefaults = .standard,
        store: any GameStore = FileGameStore.shared,
        sound: (any SoundPlaying)? = nil,
        clock: any Clock<Duration> = ContinuousClock(),
        generator: any RandomNumberGenerator = SystemRandomNumberGenerator(),
        recorder: (any GameRecording)? = nil
    ) {
        configuration = GameConfiguration(restoring: state, defaults: defaults)
        engine = GameEngine(
            state: state,
            clock: clock,
            generator: generator,
            store: store,
            sound: sound ?? SoundPlayer.shared,
            recorder: recorder
        )
    }
}

// MARK: - Teams
extension GameManager {
    func addTeam(_ team: Team) {
        configuration.teams.append(team)
    }

    func removeTeam(_ team: Team) {
        configuration.teams.removeAll { $0.id == team.id }
        configuration.words.removeAll { word in
            team.players.contains { $0.id == word.authorId }
        }
    }

    /// Replaces a team in place, preserving its position in the list. Words
    /// by players no longer on the team leave the hat with them.
    func updateTeam(_ team: Team) {
        guard let index = configuration.teams.firstIndex(where: { $0.id == team.id }) else { return }
        let removedPlayerIds = Set(configuration.teams[index].players.map(\.id))
            .subtracting(team.players.map(\.id))
        configuration.teams[index] = team
        configuration.words.removeAll { word in
            word.authorId.map(removedPlayerIds.contains) ?? false
        }
    }

    func moveTeam(from source: IndexSet, to destination: Int) {
        configuration.teams.move(fromOffsets: source, toOffset: destination)
    }
}

// MARK: - Words
extension GameManager {
    /// Sets `player`'s words in the hat, replacing any they saved before — so
    /// saving the same player twice never duplicates their words.
    func setWords(_ texts: [String], for player: Player) {
        configuration.words.removeAll { $0.authorId == player.id }
        configuration.words.append(contentsOf: texts.map { Word(text: $0, authorId: player.id) })
    }

    /// Words other players have already put in the hat.
    func wordTexts(excluding player: Player) -> [String] {
        configuration.words
            .filter { $0.authorId != player.id }
            .map(\.text)
    }

    /// Whether any player has typed words into the hat.
    var hasTypedWords: Bool {
        configuration.words.contains { $0.authorId != nil }
    }

    /// Takes the automatically picked words (they have no author) out of the
    /// hat, so switching to typed words doesn't keep them.
    func removePickedWords() {
        configuration.words.removeAll { $0.authorId == nil }
    }

    /// Trims every player's words to `limit`, keeping the first ones they
    /// added, after the words-per-player count is lowered.
    func trimWords(toPerPlayer limit: Int) {
        var counts: [Player.ID: Int] = [:]
        configuration.words.removeAll { word in
            guard let author = word.authorId else { return false }
            counts[author, default: 0] += 1
            return counts[author, default: 0] > limit
        }
    }

    /// Replaces the hat with `count` distinct words drawn from `pool`.
    /// Used by the automatic word source, where players don't type words in.
    func fillRandomWords(count: Int, from pool: [String]) {
        configuration.words = WordEntryRules.distinct(pool.shuffled(), limit: count).map { Word(text: $0) }
    }
}

// MARK: - Game lifecycle
extension GameManager {
    /// Starts the game. Repeated calls (a double tap) are ignored by the engine.
    func startGame(startingTeamIndex: Int) {
        engine.start(configuration.makeGameState(), startingTeamIndex: startingTeamIndex)
    }

    /// Play Again: same teams, same words, scores reset.
    func rematch() {
        engine.rematch()
    }

    /// Changes the word on the card mid-turn, and in the setup too, so Play
    /// Again deals the changed word rather than the old one.
    func fixCurrentWord(to text: String) {
        engine.fixCurrentWord(to: text)
        guard let word = engine.state.currentWord,
              let index = configuration.words.firstIndex(where: { $0.id == word.id })
        else { return }
        configuration.words[index] = word
    }

    /// New Words: same teams, the hat is emptied for fresh words.
    func startOverWithNewWords() {
        engine.newWords()
        // The engine ignores this mid-game; keep the setup in step with it.
        guard engine.phase == .setup else { return }
        configuration.words = []
    }
}
