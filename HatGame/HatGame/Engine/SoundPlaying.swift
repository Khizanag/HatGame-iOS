//
//  SoundPlaying.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.26.
//

/// The game sounds the engine triggers; `SoundPlayer` is the real one.
@MainActor
protocol SoundPlaying {
    func play(_ sound: GameSound)
}

// MARK: - SoundPlayer + SoundPlaying
extension SoundPlayer: SoundPlaying {}

// MARK: - Sounds
/// Every moment of a game that makes a sound. The files are synthesized by
/// `Scripts/make-sounds.py`, except the time-up chime.
enum GameSound: CaseIterable, Sendable {
    /// Each of the get-ready countdown's 3, 2, 1.
    case countdown
    /// The countdown's Go, as the clock starts.
    case go
    /// Each of a turn's last five seconds.
    case tick
    case gotIt
    case skip
    /// A turn's clock ran out.
    case timeUp
    /// The hat was emptied, ending the round.
    case roundComplete
    /// The winner is revealed.
    case win
    /// The word on the card was changed mid-turn.
    case wordChanged

    var resource: String {
        switch self {
        case .countdown: "countdown"
        case .go: "go"
        case .tick: "tick"
        case .gotIt: "got-it"
        case .skip: "skip"
        case .timeUp: "time-up"
        case .roundComplete: "round-complete"
        case .win: "win"
        case .wordChanged: "word-changed"
        }
    }

    /// The frequent sounds sit lower, so a fast turn never grates.
    var volume: Float {
        switch self {
        case .tick: 0.45
        case .gotIt, .skip: 0.6
        case .countdown, .go, .wordChanged: 0.75
        case .timeUp, .roundComplete, .win: 1
        }
    }
}
