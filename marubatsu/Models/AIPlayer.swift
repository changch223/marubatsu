//
//  AIPlayer.swift
//  marubatsu
//
//  本ゲーム専用の探索 AI（UI 非依存）。
//  ・反復深化 α-β。ライン集計は差分更新し、make/undo で高速に読む
//  ・読む量は「秒数」ではなく「着手の試行回数」で区切る＝どの端末でも同じ手を返す
//  ・弱い相手は読みの浅さと「緩手」の割合で作る。緩手も seed から決まる
//

import Foundation

/// 相手の強さ。
nonisolated struct AIProfile: Codable, Equatable, Sendable {
    var depth: Int
    /// 各局面で読む候補手の数。
    var beam: Int
    /// 着手の試行回数の上限。
    var budget: Int
    /// 緩手を打つ割合（0...1）。
    var slip: Double

    static let maxHard = AIProfile(depth: 8, beam: 14, budget: 1_500_000, slip: 0)
}

/// 端末に依存しない決定的な乱数。
nonisolated struct SplitMix64: RandomNumberGenerator, Sendable {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}

nonisolated enum AIPlayer {

    /// 現手番の着手を1つ返す。返値は常に合法手。同じ局面・profile・seed なら同じ手。
    static func chooseMove(engine: GameEngine,
                           profile: AIProfile = .maxHard,
                           seed: UInt64 = 0) -> Int {
        var b = SearchBoard(engine)
        let legal = b.legalMoves()
        guard let first = legal.first else { return 0 }
        let me = b.turn

        // 即勝ちは緩手でも必ず取る。
        for c in legal {
            let u = b.make(c)
            let won = b.winner == me
            b.undo(u)
            if won { return c }
        }

        var rng = SplitMix64(seed: seed &+ UInt64(engine.moveCount) &* 1_000_003
                                 &+ UInt64(engine.streak) &* 7_919)
        if profile.slip > 0, rng.unit() < profile.slip {
            return legal[Int(rng.next() % UInt64(legal.count))]
        }

        var left = profile.budget
        var best = first
        for depth in 1...max(1, profile.depth) {
            guard let r = b.bestRoot(depth: depth, beam: profile.beam,
                                     preferred: best, left: &left) else { break }
            best = r.move
            if abs(r.value) > SearchBoard.win / 2 { break }
        }
        return best
    }
}

/// 探索用の可変盤。0=空 1=O 2=X。評価は X 視点。
nonisolated struct SearchBoard {
    static let win = 10_000_000

    struct Undo {
        let cell: Int, old: UInt8, turn: UInt8, last: Int
        let lo: UInt64, hi: UInt64, moves: Int, winner: UInt8
    }

    let n: Int, count: Int, seal: Int
    private let linesOf: [[Int]]
    private let weight: [Int]           // 完成まであと k マスのラインの価値
    private var cell: [UInt8]
    private var stack: [UInt8]
    private var lineO: [Int], lineX: [Int]
    private var total = [0, 0, 0]
    private var score = 0
    private var last: Int
    private var lo: UInt64 = 0, hi: UInt64 = 0   // この手番で置いたマス
    private var moves: Int
    private(set) var turn: UInt8
    private(set) var winner: UInt8 = 0

    init(_ e: GameEngine) {
        n = e.size; count = e.cellCount; seal = e.sealLimit
        cell = e.board.map { $0 == .empty ? 0 : ($0 == .o ? 1 : 2) }
        stack = e.stacks.map { UInt8($0) }
        last = e.lastMove ?? -1
        moves = e.movesThisTurn
        turn = e.currentPlayer == .o ? 1 : 2
        var of = Array(repeating: [Int](), count: e.cellCount)
        for (k, line) in e.lines.enumerated() { for c in line { of[c].append(k) } }
        linesOf = of
        lineO = e.lines.map { l in l.reduce(0) { $0 + (e.board[$1] == .o ? 1 : 0) } }
        lineX = e.lines.map { l in l.reduce(0) { $0 + (e.board[$1] == .x ? 1 : 0) } }
        let near = [30_000, 1_200, 260, 70, 24, 9]
        let size = e.size
        weight = (0...size).map { $0 < near.count ? near[$0] : max(0, size - $0) }
        for c in cell { total[Int(c)] += 1 }
        for k in lineO.indices { score += weight[n - lineX[k]] - weight[n - lineO[k]] }
        for c in e.placedThisTurn { mark(c) }
    }

    private mutating func mark(_ c: Int) {
        if c < 64 { lo |= 1 << UInt64(c) } else { hi |= 1 << UInt64(c - 64) }
    }
    private func isLegal(_ c: Int) -> Bool {
        if c == last || Int(stack[c]) >= seal { return false }
        return c < 64 ? (lo >> UInt64(c)) & 1 == 0 : (hi >> UInt64(c - 64)) & 1 == 0
    }
    func legalMoves() -> [Int] { (0..<count).filter(isLegal) }
    private func hasLegal() -> Bool {
        for c in 0..<count where isLegal(c) { return true }
        return false
    }

    private mutating func set(_ c: Int, _ v: UInt8) {
        let old = cell[c]
        if old == v { return }
        total[Int(old)] -= 1; total[Int(v)] += 1
        for k in linesOf[c] {
            score -= weight[n - lineX[k]] - weight[n - lineO[k]]
            if old == 1 { lineO[k] -= 1 } else if old == 2 { lineX[k] -= 1 }
            if v == 1 { lineO[k] += 1 } else if v == 2 { lineX[k] += 1 }
            score += weight[n - lineX[k]] - weight[n - lineO[k]]
        }
        cell[c] = v
    }
    private func full(_ p: UInt8) -> Int {
        var t = 0
        if p == 1 { for v in lineO where v == n { t += 1 } }
        else { for v in lineX where v == n { t += 1 } }
        return t
    }

    mutating func make(_ c: Int) -> Undo {
        let u = Undo(cell: c, old: cell[c], turn: turn, last: last,
                     lo: lo, hi: hi, moves: moves, winner: winner)
        let me = turn, other = 3 - turn
        set(c, cell[c] == me ? other : me)
        stack[c] += 1
        last = c
        mark(c)
        if full(me) >= 2 { winner = me; return u }
        if full(other) >= 2 { winner = other; return u }
        moves += 1
        let done = me == 1 ? total[1] >= total[2] + 1 : total[2] >= total[1]
        if done || moves >= count { pass() }
        if !hasLegal() {
            if lo != 0 || hi != 0 { pass() }
            if !hasLegal() {
                winner = (full(1), total[1]) > (full(2), total[2]) ? 1 : 2
            }
        }
        return u
    }
    private mutating func pass() { turn = 3 - turn; lo = 0; hi = 0; moves = 0 }

    mutating func undo(_ u: Undo) {
        set(u.cell, u.old)
        stack[u.cell] -= 1
        turn = u.turn; last = u.last; lo = u.lo; hi = u.hi
        moves = u.moves; winner = u.winner
    }

    private func value(_ ply: Int) -> Int {
        switch winner {
        case 1: return -(Self.win - ply)
        case 2: return Self.win - ply
        default: return score
        }
    }

    /// 有望な順に最大 beam 手。
    private mutating func ordered(beam: Int, preferred: Int?, left: inout Int) -> [Int] {
        let sign = turn == 2 ? 1 : -1
        var s: [(c: Int, v: Int)] = []
        s.reserveCapacity(count)
        for c in 0..<count where isLegal(c) {
            let u = make(c)
            var v = value(0) * sign
            undo(u)
            if c == preferred { v += 2 * Self.win }
            s.append((c, v))
        }
        left -= s.count
        s.sort { $0.v != $1.v ? $0.v > $1.v : $0.c < $1.c }
        return s.prefix(beam).map(\.c)
    }

    /// 予算内に読み切れなければ nil。
    mutating func bestRoot(depth: Int, beam: Int, preferred: Int,
                           left: inout Int) -> (move: Int, value: Int)? {
        let maxing = turn == 2
        var best = (move: preferred, value: maxing ? Int.min : Int.max)
        var a = Int.min, b = Int.max
        // 根では候補を広めに取る。
        for c in ordered(beam: beam * 2, preferred: preferred, left: &left) {
            let u = make(c)
            let v = search(depth - 1, 1, beam, a, b, &left)
            undo(u)
            guard let v else { return nil }
            if maxing ? v > best.value : v < best.value { best = (c, v) }
            if maxing { a = max(a, v) } else { b = min(b, v) }
        }
        return best
    }

    private mutating func search(_ depth: Int, _ ply: Int, _ beam: Int,
                                 _ alpha: Int, _ beta: Int, _ left: inout Int) -> Int? {
        if winner != 0 { return value(ply) }
        if left <= 0 { return nil }
        let maxing = turn == 2
        if depth <= 0 {
            // 静止評価: 手番側に即勝ちがあれば勝ちとみなす。
            for c in 0..<count where isLegal(c) {
                let me = turn
                let u = make(c)
                let w = winner == me
                undo(u)
                left -= 1
                if w { return maxing ? Self.win - ply - 1 : -(Self.win - ply - 1) }
            }
            return score
        }
        var a = alpha, b = beta
        var best = maxing ? Int.min : Int.max
        for c in ordered(beam: beam, preferred: nil, left: &left) {
            let u = make(c)
            let v = search(depth - 1, ply + 1, beam, a, b, &left)
            undo(u)
            guard let v else { return nil }
            if maxing { best = max(best, v); a = max(a, v) }
            else { best = min(best, v); b = min(b, v) }
            if a >= b { break }
        }
        return best
    }
}
