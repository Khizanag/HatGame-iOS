//
//  OnlineResultsView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 22.12.24.
//

import DesignBook
import Navigation
import Networking
import SwiftUI

/// Game Over for an online or nearby game: the shared finale, the same on
/// every device in the room, then home.
struct OnlineResultsView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(RoomManager.self) private var roomManager

    private var record: GameRecord? {
        roomManager.room.flatMap { GameRecord(room: $0, mode: mode) }
    }

    private var mode: GameRecord.Mode {
        roomManager is LocalRoomManager ? .nearby : .online
    }

    var body: some View {
        content
            .navigationTitle(localized("onlineResults.title"))
            .setDefaultStyle()
            .task { recordGame() }
    }
}

// MARK: - Composition
private extension OnlineResultsView {
    @ViewBuilder
    var content: some View {
        if let record {
            GameFinale(record: record) {
                PrimaryButton(title: localized("onlineResults.returnHome"), icon: "house.fill", action: leaveRoom)
                    .accessibilityIdentifier("onlineResults.returnHome")
            }
        } else {
            Color.clear
        }
    }

    func leaveRoom() {
        Task {
            try? await roomManager.leaveRoom()
            navigator.dismiss()
        }
    }
}

// MARK: - History
private extension OnlineResultsView {
    /// Keeps the game in History; the record's key makes a second showing a no-op.
    func recordGame() {
        guard let record else { return }
        GameHistory.shared.record(record)
    }
}
