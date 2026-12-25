//
//  MoveKind.swift
//  marubatsu
//
//  あなたの1手の種類。結果カードは場所を隠し、種類だけを並べる（ネタバレ防止）。
//

import Foundation

nonisolated enum MoveKind: String, Codable, Equatable, Sendable {
    case place, capture, seal

    var symbol: String {
        switch self {
        case .place: "○"
        case .capture: "◎"
        case .seal: "■"
        }
    }

    /// engine に index を打つ前に呼ぶ。
    static func of(_ index: Int, in engine: GameEngine) -> MoveKind {
        if engine.stacks[index] + 1 >= engine.sealLimit { return .seal }
        return engine.board[index] == engine.currentPlayer.opponent ? .capture : .place
    }
}
