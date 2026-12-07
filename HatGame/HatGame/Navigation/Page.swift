//
//  Page.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import Navigation
import SwiftUI

// MARK: - App Pages
extension Page {
    static var home: Page<HomeView> {
        Page<HomeView>(id: "home") {
            HomeView()
        }
    }

    static var rules: Page<RulesView> {
        Page<RulesView>(id: "rules") {
            RulesView()
        }
    }

    static var history: Page<HistoryView> {
        Page<HistoryView>(id: "history") {
            HistoryView()
        }
    }

    static func gameRecap(_ id: GameRecord.ID) -> Page<GameRecapView> {
        Page<GameRecapView>(id: "gameRecap-\(id)") {
            GameRecapView(recordId: id)
        }
    }

    static var settings: Page<SettingsView> {
        Page<SettingsView>(id: "settings") {
            SettingsView()
        }
    }

    static var developerInfo: Page<DeveloperInfoView> {
        Page<DeveloperInfoView>(id: "developerInfo") {
            DeveloperInfoView()
        }
    }

    static var feedback: Page<FeedbackView> {
        Page<FeedbackView>(id: "feedback") {
            FeedbackView()
        }
    }

    static var appIconSelection: Page<AppIconSelectionView> {
        Page<AppIconSelectionView>(id: "appIconSelection") {
            AppIconSelectionView()
        }
    }

    static var defaultsSettings: Page<DefaultsSettingsView> {
        Page<DefaultsSettingsView>(id: "defaultsSettings") {
            DefaultsSettingsView()
        }
    }

    static var teamSetup: Page<GameFlowView> {
        Page<GameFlowView>(id: "teamSetup") {
            GameFlowView()
        }
    }

    static var timerSettings: Page<TimerSettingsView> {
        Page<TimerSettingsView>(id: "timerSettings") {
            TimerSettingsView()
        }
    }

    static var wordSource: Page<WordSourceView> {
        Page<WordSourceView>(id: "wordSource") {
            WordSourceView()
        }
    }

    static var wordInput: Page<WordInputView> {
        Page<WordInputView>(id: "wordInput") {
            WordInputView()
        }
    }

    static var wordGeneration: Page<WordGenerationView> {
        Page<WordGenerationView>(id: "wordGeneration") {
            WordGenerationView()
        }
    }

    static var randomization: Page<RandomizationView> {
        Page<RandomizationView>(id: "randomization") {
            RandomizationView()
        }
    }

    /// The single-device game loop (next team, turn, results) as one page.
    static var gameLoop: Page<GameLoopView> {
        Page<GameLoopView>(id: "gameLoop") {
            GameLoopView()
        }
    }

    /// Re-enters a saved single-device game, straight into its game loop.
    static func resumeGame(_ state: GameState) -> Page<GameFlowView> {
        Page<GameFlowView>(id: "resumeGame") {
            GameFlowView(launch: .resume(state))
        }
    }

    // MARK: - Online Pages
    static var onlineFlow: Page<OnlineFlowView> {
        Page<OnlineFlowView>(id: "onlineFlow") {
            OnlineFlowView()
        }
    }

    static var onlineMenu: Page<OnlineMenuView> {
        Page<OnlineMenuView>(id: "onlineMenu") {
            OnlineMenuView()
        }
    }

    static var createRoom: Page<RoomCreationView> {
        Page<RoomCreationView>(id: "createRoom") {
            RoomCreationView()
        }
    }

    static var joinRoom: Page<RoomJoinView> {
        Page<RoomJoinView>(id: "joinRoom") {
            RoomJoinView()
        }
    }

    /// The "session" destination once a player has joined or created a room.
    /// Internally it's `OnlineGameFlowView`, which renders the lobby while
    /// waiting and swaps in the gameplay views as the room status / game
    /// phase progresses.
    static func roomLobby(roomCode: String) -> Page<OnlineGameFlowView> {
        Page<OnlineGameFlowView>(id: "roomLobby-\(roomCode)") {
            OnlineGameFlowView()
        }
    }

    // MARK: - Sheets
    /// Presented with `navigator.presentSheet`, never by the screen itself
    /// (constitution article 13).
    static func addTeam(onCreate: @escaping (Team) -> Void) -> Page<AddTeamSheet> {
        Page<AddTeamSheet>(id: "addTeam") {
            AddTeamSheet(onCreate: onCreate)
        }
    }

    static func editTeam(_ team: Team) -> Page<EditTeamSheet> {
        Page<EditTeamSheet>(id: "editTeam-\(team.id)") {
            EditTeamSheet(team: team)
        }
    }

    static var standings: Page<StandingsSheet> {
        Page<StandingsSheet>(id: "standings") {
            StandingsSheet()
        }
    }

    static var fixWord: Page<FixWordSheet> {
        Page<FixWordSheet>(id: "fixWord") {
            FixWordSheet()
        }
    }

    static var createOnlineTeam: Page<OnlineTeamCreationView> {
        Page<OnlineTeamCreationView>(id: "createOnlineTeam") {
            OnlineTeamCreationView()
        }
    }

    // MARK: - Local (Multipeer) Pages
    static var localFlow: Page<LocalFlowView> {
        Page<LocalFlowView>(id: "localFlow") {
            LocalFlowView()
        }
    }

    static var localHostSetup: Page<LocalHostSetupView> {
        Page<LocalHostSetupView>(id: "localHostSetup") {
            LocalHostSetupView()
        }
    }

    static var localBrowser: Page<LocalRoomBrowser> {
        Page<LocalRoomBrowser>(id: "localBrowser") {
            LocalRoomBrowser()
        }
    }

    static func localSession(roomCode: String) -> Page<LocalSessionView> {
        Page<LocalSessionView>(id: "localSession-\(roomCode)") {
            LocalSessionView()
        }
    }
}
