//
//  GameEngineSoundTests.swift
//  HatGameTests
//

@testable import HatGame
import Testing

@MainActor
@Suite("Game engine sounds", .timeLimit(.minutes(1)))
struct GameEngineSoundTests {
    private let clock = ManualClock()
    private let sound = SoundSpy()

    @Test("A guess chimes, a skip whooshes, and the guess that empties the hat plays the round's end")
    func guessesAndSkipsPlayTheirSounds() {
        let engine = makeEngine()
        engine.beginTurn(explainerIndex: 0)

        engine.skip()
        engine.guess()
        engine.guess()
        engine.guess()

        #expect(sound.played == [.skip, .gotIt, .gotIt, .roundComplete])
    }

    @Test("A turn ticks through its last five seconds, then the time-up chime plays")
    func lastSecondsTick() async {
        let engine = makeEngine(roundDuration: 8)
        engine.beginTurn(explainerIndex: 0)

        await advance(seconds: 2)
        #expect(sound.count(of: .tick) == 0)

        await advance(seconds: 6)
        #expect(sound.count(of: .tick) == 5)
        #expect(sound.played.last == .timeUp)
    }

    @Test("An intent the rules ignore makes no sound")
    func ignoredIntentsAreSilent() {
        let engine = makeEngine(words: Fixtures.words(["only"]))
        engine.guess()
        engine.beginTurn(explainerIndex: 0)
        engine.skip()

        #expect(sound.played.isEmpty)
    }
}

// MARK: - Helpers
private extension GameEngineSoundTests {
    func makeEngine(words: [Word] = Fixtures.words(), roundDuration: Int = 60) -> GameEngine {
        let setup = Fixtures.state(teams: Fixtures.teams(), words: words, roundDuration: roundDuration)
        let engine = GameEngine(
            state: setup,
            clock: clock,
            generator: SeededGenerator(),
            store: RecordingGameStore(),
            sound: sound
        )
        engine.start(setup, startingTeamIndex: 0)
        return engine
    }

    func advance(seconds: Int) async {
        for _ in 0..<seconds {
            await settle()
            await clock.advance(by: .seconds(1))
        }
    }
}
