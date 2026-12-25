//
//  Opponent.swift
//  marubatsu
//
//  塔の各階で待つ相手。強さは自動対局（守る bot）で段階になるよう調整。
//

import Foundation

nonisolated struct Opponent: Equatable, Sendable, Identifiable {
    let id: Int              // 0...6（盤サイズ - 4）
    let profile: AIProfile

    var size: Int { GameEngine.minSize + id }

    var name: String {
        switch id {
        case 0: String(localized: "見習い")
        case 1: String(localized: "いたずら小僧")
        case 2: String(localized: "番人")
        case 3: String(localized: "師範")
        case 4: String(localized: "軍師")
        case 5: String(localized: "鬼")
        default: String(localized: "Max Hard")
        }
    }
    /// 対局前のひとこと。
    var greeting: String {
        switch id {
        case 0: String(localized: "お手柔らかに。まずは置いてみよう。")
        case 1: String(localized: "そのマス、もらっちゃうよ。")
        case 2: String(localized: "ここから先は、簡単には通さない。")
        case 3: String(localized: "ここからは2回で封印だ。無駄打ちするな。")
        case 4: String(localized: "その手の先も、もう読んである。")
        case 5: String(localized: "ここまで来た者は少ない。")
        default: String(localized: "手加減はしない。")
        }
    }

    static let all: [Opponent] = [
        .init(id: 0, profile: .init(depth: 1, beam: 16, budget: 60_000, slip: 0.50)),
        .init(id: 1, profile: .init(depth: 1, beam: 16, budget: 60_000, slip: 0.35)),
        .init(id: 2, profile: .init(depth: 1, beam: 16, budget: 60_000, slip: 0.20)),
        .init(id: 3, profile: .init(depth: 1, beam: 16, budget: 100_000, slip: 0.28)),
        .init(id: 4, profile: .init(depth: 2, beam: 14, budget: 300_000, slip: 0.24)),
        .init(id: 5, profile: .init(depth: 2, beam: 14, budget: 400_000, slip: 0.14)),
        .init(id: 6, profile: .maxHard),
    ]

    static func floor(forStreak streak: Int) -> Opponent {
        all[min(max(streak, 0), all.count - 1)]
    }
}
