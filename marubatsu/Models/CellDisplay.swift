//
//  CellDisplay.swift
//  marubatsu
//
//  盤面1マスの表示用 DTO。
//

import Foundation

struct CellDisplay: Equatable, Identifiable {
    let id: Int
    let mark: Mark
    /// このラウンドで重ねた回数（積み上がりの厚み）。
    let stack: Int
    let isSealed: Bool
    let isLastMove: Bool
    let isWinning: Bool
    let isForbidden: Bool
}
