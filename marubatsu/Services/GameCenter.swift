//
//  GameCenter.swift
//  marubatsu
//
//  ランキング。サインインしていなくてもゲームはすべて遊べる。
//  ランキング ID は App Store Connect の設定と一致させること（store/release_2.1.md）。
//

import GameKit
import Observation

@MainActor
@Observable
final class GameCenter {
    static let shared = GameCenter()
    static let towerID = "CHIA.marubatsu.tower"
    static let dailyID = "CHIA.marubatsu.daily"

    private(set) var isSignedIn = false

    func signIn() {
        GKLocalPlayer.local.authenticateHandler = { controller, _ in
            Task { @MainActor in
                if let controller { UIApplication.topController?.present(controller, animated: true) }
                self.isSignedIn = GKLocalPlayer.local.isAuthenticated
            }
        }
    }

    func submit(_ score: Int, to id: String) {
        guard isSignedIn else { return }
        Task {
            try? await GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local,
                                                 leaderboardIDs: [id])
        }
    }

    func showLeaderboards() {
        GKAccessPoint.shared.trigger(state: .leaderboards) {}
    }
}

extension UIApplication {
    static var topController: UIViewController? {
        let scene = shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
}
