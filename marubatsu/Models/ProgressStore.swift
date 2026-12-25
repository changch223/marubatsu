//
//  ProgressStore.swift
//  marubatsu
//
//  端末内に残す記録（UserDefaults）。テストでは独立スイートを注入する。
//

import Foundation
import Observation

nonisolated struct SavedTower: Codable, Equatable {
    var engine: GameEngine
    var seed: UInt64
    var log: [MoveKind]
}

nonisolated struct DailyResult: Codable, Equatable {
    var attempts = 0
    /// 最初に勝ったときの手数。
    var moves: Int?
    var log: [MoveKind] = []
}

@MainActor
@Observable
final class ProgressStore {
    @ObservationIgnored private let defaults: UserDefaults

    /// 塔で勝ち抜いた階数の最高（0...7）。
    private(set) var bestFloor: Int
    private(set) var daily: [String: DailyResult]
    private(set) var savedTower: SavedTower?
    private(set) var gamesFinished: Int
    /// v1.0 の自己ベスト（旧ルールの連勝数）。読むだけで上書きしない。
    let legacyBestStreak: Int
    var tutorialDone: Bool { didSet { defaults.set(tutorialDone, forKey: "tutorialDone") } }
    var soundOn: Bool { didSet { defaults.set(soundOn, forKey: "soundOn") } }
    var hapticsOn: Bool { didSet { defaults.set(hapticsOn, forKey: "hapticsOn") } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        func load<T: Decodable>(_ key: String, _ type: T.Type) -> T? {
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
        }
        bestFloor = defaults.integer(forKey: "bestFloor")
        gamesFinished = defaults.integer(forKey: "gamesFinished")
        legacyBestStreak = defaults.integer(forKey: "bestStreak")
        tutorialDone = defaults.bool(forKey: "tutorialDone")
        soundOn = defaults.object(forKey: "soundOn") as? Bool ?? true
        hapticsOn = defaults.object(forKey: "hapticsOn") as? Bool ?? true
        daily = load("daily", [String: DailyResult].self) ?? [:]
        savedTower = load("savedTower", SavedTower.self)
    }

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        if let value, let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    func saveTower(_ tower: SavedTower?) {
        savedTower = tower
        save(tower, "savedTower")
    }

    func countFinishedGame() {
        gamesFinished += 1
        defaults.set(gamesFinished, forKey: "gamesFinished")
    }

    /// 更新したら true。
    @discardableResult
    func recordFloor(_ cleared: Int) -> Bool {
        guard cleared > bestFloor else { return false }
        bestFloor = cleared
        defaults.set(cleared, forKey: "bestFloor")
        return true
    }

    func recordDaily(_ key: String, won: Bool, log: [MoveKind]) {
        var r = daily[key] ?? DailyResult()
        guard r.moves == nil else { return }   // 最初の勝ちだけを記録
        r.attempts += 1
        if won { r.moves = log.count; r.log = log }
        daily[key] = r
        save(daily, "daily")
    }

    /// 今日（未勝利なら昨日）まで、何日続けて勝っているか。
    func dailyStreak(today: Date) -> Int {
        func won(_ d: Date) -> Bool { daily[DailyBoard(date: d).key]?.moves != nil }
        var day = today
        if !won(day) { day = Calendar.dailyBoard.date(byAdding: .day, value: -1, to: day)! }
        var n = 0
        while won(day) {
            n += 1
            day = Calendar.dailyBoard.date(byAdding: .day, value: -1, to: day)!
        }
        return n
    }
}
