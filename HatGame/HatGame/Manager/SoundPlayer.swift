//
//  SoundPlayer.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 30.05.26.
//

import AVFoundation
import OSLog

private let logger = Logger(subsystem: "com.khizanag.hat-game", category: "SoundPlayer")

/// Centralized, semantic sound effects for the game: callers name the moment
/// (`play(.gotIt)`) and never touch `AVAudioPlayer` directly.
///
/// Uses the `.playback` audio session category with `.mixWithOthers`, so the
/// cues are audible even when the hardware mute switch is on (one phone at a
/// party table, where the time running out is essential) while still mixing
/// over any background audio. Game Sounds in Settings silences them all.
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    private var players: [GameSound: AVAudioPlayer] = [:]

    private init() {
        configureSession()
        for sound in GameSound.allCases {
            players[sound] = makePlayer(for: sound)
        }
    }

    /// Plays `sound` from its start, unless Game Sounds is off.
    func play(_ sound: GameSound) {
        guard AppConfiguration.shared.areGameSoundsEnabled, let player = players[sound] else { return }
        activateSession()
        player.currentTime = 0
        player.play()
    }
}

// MARK: - Loading
private extension SoundPlayer {
    func makePlayer(for sound: GameSound) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: sound.resource, withExtension: "caf") else {
            logger.error("Missing bundled sound: \(sound.resource).caf")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = sound.volume
            player.prepareToPlay()
            return player
        } catch {
            logger.error("Failed to load sound \(sound.resource).caf: \(error.localizedDescription)")
            return nil
        }
    }

    /// Sets the playback category and activates the session eagerly at launch,
    /// so it is ready long before the first turn ends — the first cue is never
    /// dropped waiting on session setup.
    func configureSession() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            logger.error("Audio session configuration failed: \(error.localizedDescription)")
        }
        #endif
    }

    /// Re-asserts the active session right before playing, in case an
    /// interruption deactivated it; playback is attempted regardless.
    func activateSession() {
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
    }
}
