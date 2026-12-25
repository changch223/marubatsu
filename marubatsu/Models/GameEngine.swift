//
//  GameEngine.swift
//  marubatsu
//
//  重ねマルバツの純粋ロジック（Principle II）。仕様: specs/002-next-gen/spec.md
//  ・盤は N×N。勝利＝自分の「Nマス連ライン」を同時に2本（縦横＋主対角線2本）
//  ・1勝ごとに N が +1（4→…→10）。7勝で塔を制覇。敗北で 4×4 から
//  ・封印: 1ラウンドに同じマスへ重ねられるのは sealLimit 回まで
//  ・打てるマスが無くなったら ライン数→マス数 で判定（同数は AI の勝ち）
//

import Foundation

nonisolated enum RoundOutcome: String, Codable, Equatable, Sendable {
    case userWin
    case userLoss
}

nonisolated struct GameEngine: Codable, Equatable, Sendable {

    static let minSize = 4
    static let maxSize = 10
    static let linesToWin = 2
    /// 同じマスに重ねられる回数。広い盤は長引くので少なくする。
    static func sealLimit(forSize n: Int) -> Int { n >= 7 ? 2 : 3 }
    /// 塔の階数（4×4〜10×10）。
    static let floors = maxSize - minSize + 1

    /// 連勝数 → 盤サイズ（1勝ごとに+1、最大10）。
    static func size(forStreak streak: Int) -> Int {
        min(maxSize, minSize + streak)
    }

    /// N×N の勝利ライン（N行 + N列 + 主対角線2本、各長さN）。
    static func makeLines(_ n: Int) -> [[Int]] {
        var ls: [[Int]] = []
        for r in 0..<n { ls.append((0..<n).map { r * n + $0 }) }
        for c in 0..<n { ls.append((0..<n).map { $0 * n + c }) }
        ls.append((0..<n).map { $0 * n + $0 })
        ls.append((0..<n).map { $0 * n + (n - 1 - $0) })
        return ls
    }

    private(set) var size: Int
    private(set) var board: [Mark]
    private(set) var placers: [Mark?]
    private(set) var lines: [[Int]]
    private(set) var firstPlayer: Mark
    private(set) var currentPlayer: Mark
    private(set) var moveCount: Int
    private(set) var streak: Int
    private(set) var lastMove: Int?
    private(set) var roundResult: RoundOutcome?
    private(set) var movesThisTurn: Int
    private(set) var placedThisTurn: Set<Int>
    /// このラウンドで各マスに重ねた回数。
    private(set) var stacks: [Int]
    /// 2ラインではなく判定で決着したか。
    private(set) var decidedByCount = false

    var cellCount: Int { size * size }
    var winLength: Int { size }
    var sealLimit: Int { Self.sealLimit(forSize: size) }
    var maxMovesPerTurn: Int { cellCount }

    /// 10×10 に勝った＝塔を制覇。
    var isCompleteVictory: Bool { streak >= Self.floors }

    init(size: Int = GameEngine.minSize) {
        self.size = size
        board = Array(repeating: .empty, count: size * size)
        placers = Array(repeating: nil, count: size * size)
        lines = GameEngine.makeLines(size)
        firstPlayer = .o
        currentPlayer = .o
        moveCount = 0
        streak = 0
        lastMove = nil
        roundResult = nil
        movesThisTurn = 0
        placedThisTurn = []
        stacks = Array(repeating: 0, count: size * size)
    }

    /// 既定の配置から始める（体験問題・今日の一局）。O の手番。
    init(size: Int, marks: [Mark], stacks: [Int]? = nil) {
        precondition(marks.count == size * size)
        self.init(size: size)
        board = marks
        placers = marks.map { $0 == .empty ? nil : $0 }
        if let stacks { self.stacks = stacks }
    }

    // MARK: - 集計

    func isSealed(_ index: Int) -> Bool { stacks[index] >= sealLimit }

    var legalCells: [Int] {
        let f = forbiddenCells
        return (0..<cellCount).filter { !f.contains($0) }
    }

    func markCount(_ mark: Mark) -> Int {
        guard mark != .empty else { return 0 }
        return board.reduce(0) { $0 + ($1 == mark ? 1 : 0) }
    }

    func hasLine(_ mark: Mark) -> Bool {
        guard mark != .empty else { return false }
        return lines.contains { line in line.allSatisfy { board[$0] == mark } }
    }

    func lineCount(_ mark: Mark) -> Int {
        guard mark != .empty else { return 0 }
        return lines.reduce(0) { acc, line in
            acc + (line.allSatisfy { board[$0] == mark } ? 1 : 0)
        }
    }

    func completedLines(_ mark: Mark) -> [[Int]] {
        guard mark != .empty else { return [] }
        return lines.filter { line in line.allSatisfy { board[$0] == mark } }
    }

    var isRoundOver: Bool { roundResult != nil }

    /// この着手で置けないマス: 直前マス＋この手番で既に置いたマス＋封印マス。
    var forbiddenCells: Set<Int> {
        var s = placedThisTurn
        if let l = lastMove { s.insert(l) }
        for i in 0..<cellCount where isSealed(i) { s.insert(i) }
        return s
    }

    /// UI 用: 現手番で目標到達まで残り何手か（最低1、ラウンド終了時0）。
    var movesRemainingThisTurn: Int {
        guard !isRoundOver else { return 0 }
        let o = markCount(.o)
        let x = markCount(.x)
        let need = currentPlayer == .o ? (x - o) + 1 : (o - x)
        return max(1, need)
    }

    // MARK: - 進行

    private func turnSatisfied(for player: Mark) -> Bool {
        let o = markCount(.o)
        let x = markCount(.x)
        return player == .o ? (o >= x + 1) : (x >= o)
    }

    private mutating func beginTurn(for player: Mark) {
        currentPlayer = player
        movesThisTurn = 0
        placedThisTurn = []
    }

    /// 着手。重ね置き可。禁止マス／ラウンド確定後は不可。
    @discardableResult
    mutating func place(at index: Int) -> Bool {
        guard (0..<cellCount).contains(index), roundResult == nil else { return false }
        if forbiddenCells.contains(index) { return false }
        let mover = currentPlayer

        board[index] = board[index].combine(placing: mover)
        placers[index] = mover
        lastMove = index
        stacks[index] += 1
        placedThisTurn.insert(index)
        moveCount += 1

        if lineCount(mover) >= Self.linesToWin {
            roundResult = (mover == .o) ? .userWin : .userLoss
            return true
        } else if lineCount(mover.opponent) >= Self.linesToWin {
            roundResult = (mover.opponent == .o) ? .userWin : .userLoss
            return true
        }

        movesThisTurn += 1
        if turnSatisfied(for: mover) || movesThisTurn >= maxMovesPerTurn {
            beginTurn(for: mover.opponent)
        }
        resolveIfStuck()
        return true
    }

    /// 打てるマスが無ければ相手へ手番を渡し、双方打てなければ判定で決着。
    private mutating func resolveIfStuck() {
        guard forbiddenCells.count >= cellCount else { return }
        if !placedThisTurn.isEmpty {
            beginTurn(for: currentPlayer.opponent)
            if forbiddenCells.count < cellCount { return }
        }
        let o = (lineCount(.o), markCount(.o)), x = (lineCount(.x), markCount(.x))
        decidedByCount = true
        roundResult = o > x ? .userWin : .userLoss
    }

    func outcome() -> RoundOutcome? { roundResult }

    /// 既存マークを左上に温存して N×N へ拡張。
    private mutating func expand(to ns: Int) {
        var nb = Array(repeating: Mark.empty, count: ns * ns)
        var np = Array(repeating: Mark?.none, count: ns * ns)
        for r in 0..<size {
            for c in 0..<size {
                nb[r * ns + c] = board[r * size + c]
                np[r * ns + c] = placers[r * size + c]
            }
        }
        size = ns
        board = nb
        placers = np
        lines = GameEngine.makeLines(ns)
    }

    /// 勝った2ラインの○と、同じ数までの×が砕けて消える。
    /// 残すと次の盤で「あと1手」になり、勝負が始まる前に決まってしまうため。
    private mutating func crumble() {
        for i in Set(completedLines(.o).flatMap { $0 }) {
            board[i] = .empty
            placers[i] = nil
        }
        var extra = markCount(.x) - markCount(.o)
        for i in board.indices.reversed() where extra > 0 && board[i] == .x {
            board[i] = .empty
            placers[i] = nil
            extra -= 1
        }
    }

    /// 次ラウンドへ。userWin で連勝+1・先手交代。盤を拡張（印は温存、重ね回数は0へ）。
    mutating func startNextRound(after outcome: RoundOutcome) {
        if outcome == .userWin {
            crumble()
            streak += 1
            firstPlayer = firstPlayer.opponent
            let ns = Self.size(forStreak: streak)
            if ns > size { expand(to: ns) }
        }
        moveCount = 0
        roundResult = nil
        decidedByCount = false
        stacks = Array(repeating: 0, count: cellCount)
        lastMove = nil
        beginTurn(for: firstPlayer)
    }

    /// 連戦リセット（連勝0・4×4 空盤面・ユーザー先手）。
    mutating func resetSession() { self = GameEngine() }
}
