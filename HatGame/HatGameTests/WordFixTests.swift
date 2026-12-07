//
//  WordFixTests.swift
//  HatGameTests
//

import Foundation
@testable import HatGame
import Testing

@Suite("Changing the word on the card")
struct WordFixTests {
    // MARK: - Rules
    @Test("A paused turn's word takes the new text and keeps its id, author, and place in the hat")
    func fixReplacesTheText() throws {
        let paused = Self.paused()
        let word = try #require(paused.currentWord)

        let fixed = GameRules.fixCurrentWord(paused, to: "  Lantern ")

        let changed = try #require(fixed.currentWord)
        #expect(changed.text == "Lantern")
        #expect(changed.id == word.id)
        #expect(changed.authorId == word.authorId)
        #expect(fixed.remainingWordIds == paused.remainingWordIds)
        #expect(fixed.words.count == paused.words.count)
        #expect(fixed.turn == paused.turn)
        #expect(fixed.isConsistent)
    }

    @Test("A word can't change while the clock runs, or between turns")
    func fixNeedsAPausedTurn() {
        let running = Self.playing()
        let nextTeam = Fixtures.started()

        #expect(GameRules.fixCurrentWord(running, to: "Lantern") == running)
        #expect(GameRules.fixCurrentWord(nextTeam, to: "Lantern") == nextTeam)
        #expect(!GameRules.canFixCurrentWord(running))
        #expect(GameRules.canFixCurrentWord(Self.paused()))
    }

    @Test(
        "A blank, unchanged, or repeated word is refused, and says why",
        arguments: [
            ("   ", GameRules.WordFixProblem.empty),
            ("one", .unchanged),
            (" one ", .unchanged),
            ("TWO", .duplicate),
            ("thrée", .duplicate),
        ]
    )
    func refusals(text: String, problem: GameRules.WordFixProblem) {
        let paused = Self.paused()

        #expect(GameRules.problem(fixingCurrentWordTo: text, in: paused) == problem)
        #expect(GameRules.fixCurrentWord(paused, to: text) == paused)
    }

    @Test("Fixing only the case is a change")
    func caseFixIsAllowed() {
        let paused = Self.paused()

        #expect(GameRules.problem(fixingCurrentWordTo: "One", in: paused) == nil)
        #expect(GameRules.fixCurrentWord(paused, to: "One").currentWord?.text == "One")
    }

    @Test("A changed word is scored, and comes back in later rounds, as changed")
    func changedWordIsScoredAsChanged() throws {
        var generator = SeededGenerator()
        let fixed = GameRules.resume(GameRules.fixCurrentWord(Self.paused(), to: "Lantern"))

        let guessed = GameRules.guess(fixed, remaining: .seconds(20), using: &generator)

        #expect(guessed.turnGuessedWords.map(\.text) == ["Lantern"])
        let finished = guessed.guessingAll()
        #expect(finished.words.contains { $0.text == "Lantern" })
        #expect(!finished.words.contains { $0.text == "one" })
    }

    // MARK: - Author
    @Test("A word's author is found with their team; a picked word has none")
    func authorLookup() throws {
        let teams = Fixtures.teams()
        let author = teams[1].players[1]
        let state = Fixtures.state(
            teams: teams,
            words: [Word(text: "mine", authorId: author.id), Word(text: "picked")]
        )

        let found = try #require(state.author(of: state.words[0]))
        #expect(found.player == author)
        #expect(found.team.id == teams[1].id)
        #expect(state.author(of: state.words[1]) == nil)
    }
}

// MARK: - Engine and setup
@MainActor
@Suite("Changing the word in a running game", .timeLimit(.minutes(1)))
struct WordFixEngineTests {
    private let sound = SoundSpy()
    private let store = RecordingGameStore()

    @Test("Changing the word plays its sound and saves the game; a refused change is silent")
    func engineChangesTheWord() throws {
        let engine = GameEngine(
            state: Fixtures.state(words: Fixtures.words(["one"])),
            clock: ManualClock(),
            generator: SeededGenerator(),
            store: store,
            sound: sound
        )
        engine.start(Fixtures.state(words: Fixtures.words(["one"])), startingTeamIndex: 0)
        engine.beginTurn(explainerIndex: 0)

        engine.fixCurrentWord(to: "Lantern")
        #expect(sound.played.isEmpty)

        engine.pause()
        engine.fixCurrentWord(to: "one")
        #expect(sound.played.isEmpty)

        engine.fixCurrentWord(to: "Lantern")
        #expect(sound.played == [.wordChanged])
        #expect(engine.state.currentWord?.text == "Lantern")
        #expect(engine.isPaused)
    }

    @Test("A changed word stays changed in the setup, so Play Again deals it")
    func managerKeepsTheSetupInStep() throws {
        let manager = GameManager(
            configuration: GameConfiguration(teams: Fixtures.teams(count: 2), words: Fixtures.words(["one"])),
            store: store,
            sound: sound
        )
        manager.startGame(startingTeamIndex: 0)
        manager.engine.beginTurn(explainerIndex: 0)
        manager.engine.pause()

        manager.fixCurrentWord(to: "Lantern")

        #expect(manager.configuration.words.map(\.text) == ["Lantern"])
        #expect(manager.configuration.words.map(\.id) == manager.engine.state.words.map(\.id))
    }
}

// MARK: - Helpers
private extension WordFixTests {
    static func playing() -> GameState {
        Fixtures.playing(words: Fixtures.words(["one", "two", "three"]))
    }

    /// A paused turn whose card shows "one".
    static func paused() -> GameState {
        var state = GameRules.pause(playing(), remaining: .seconds(30))
        state.currentWordId = state.words.first { $0.text == "one" }?.id
        return state
    }
}
