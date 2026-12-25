//
//  DailyBoard.swift
//  marubatsu
//
//  今日の一局。日付だけから全員に同じ盤面と相手を作る（通信なし・決定的）。
//

import Foundation

extension Calendar {
    /// 今日の一局は世界中で日本時間の0時に切り替わる。Game Center のランキングの区切りと同じにして、
    /// 別の日の盤面の手数が混ざらないようにする。端末の暦設定（和暦など）にも左右されない。
    nonisolated static let dailyBoard: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c
    }()
}

nonisolated struct DailyBoard: Codable, Equatable, Sendable {
    let key: String      // "2026-12-25"
    let number: Int      // 第何回

    static let size = 5
    static let profile = AIProfile(depth: 2, beam: 14, budget: 200_000, slip: 0.15)

    init(date: Date) {
        let c = Calendar.dailyBoard.dateComponents([.year, .month, .day], from: date)
        key = String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let start = utc.date(from: DateComponents(year: 2026, month: 12, day: 31))!
        let day = utc.date(from: DateComponents(year: c.year, month: c.month, day: c.day))!
        number = max(1, utc.dateComponents([.day], from: start, to: day).day!)
    }

    /// FNV-1a。Hasher は起動ごとに変わるので使わない。
    var seed: UInt64 {
        key.utf8.reduce(0xcbf2_9ce4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
    }

    /// ○5・×5 を散らした 5×5。どちらも1列に4つ以上は並べない。
    func makeEngine() -> GameEngine {
        var rng = SplitMix64(seed: seed)
        let n = Self.size
        let lines = GameEngine.makeLines(n)
        while true {
            var cells = Array(0..<(n * n))
            for i in stride(from: cells.count - 1, to: 0, by: -1) {
                cells.swapAt(i, Int(rng.next() % UInt64(i + 1)))
            }
            var marks = Array(repeating: Mark.empty, count: n * n)
            for i in 0..<5 { marks[cells[i]] = .o; marks[cells[i + 5]] = .x }
            let calm = lines.allSatisfy { l in
                l.filter { marks[$0] == .o }.count < 4 && l.filter { marks[$0] == .x }.count < 4
            }
            if calm { return GameEngine(size: n, marks: marks) }
        }
    }
}
