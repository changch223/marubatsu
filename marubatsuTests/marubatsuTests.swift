//
//  marubatsuTests.swift
//  marubatsuTests
//
//  ゲームロジックの網羅テスト（Constitution Principle II）。
//  ルール: 4x4／4目（縦横＋主対角線2本）／交互1手／重ね置き可だが相手の直前マス禁止／
//  3並びでなく4並べた瞬間に勝ち／引き分けなし／勝利で先手交代／奪取補償なし。
//

import Testing
import Foundation
import Observation
@testable import marubatsu

// MARK: - Mark

struct MarkTests {

    @Test func opponent() {
        #expect(Mark.o.opponent == .x)
        #expect(Mark.x.opponent == .o)
        #expect(Mark.empty.opponent == .empty)
    }

    @Test func combineAllSixInputs() {
        #expect(Mark.empty.combine(placing: .o) == .o)
        #expect(Mark.empty.combine(placing: .x) == .x)
        #expect(Mark.o.combine(placing: .o) == .x)
        #expect(Mark.x.combine(placing: .x) == .o)
        #expect(Mark.x.combine(placing: .o) == .o)
        #expect(Mark.o.combine(placing: .x) == .x)
    }
}

// MARK: - GameEngine（4x4 / 4目）

struct GameEngineTests {

    @Test func boardStartsAt4x4With10Lines() {
        let e = GameEngine()
        #expect(e.cellCount == 16)
        #expect(e.size == 4)
        #expect(e.winLength == 4)
        #expect(e.lines.count == 10)                    // 4行+4列+対角2
        #expect(GameEngine.linesToWin == 2)             // 2ライン同時で勝ち
        #expect(e.board.count == 16)
        #expect(e.lines.allSatisfy { $0.count == 4 })
    }

    @Test func boardGrowsEveryWinAndSevenWinsConquer() {
        var e = GameEngine()
        for floor in 1...6 {
            e.startNextRound(after: .userWin)
            #expect(e.size == 4 + floor && !e.isCompleteVictory)
        }
        e.startNextRound(after: .userWin)
        #expect(e.size == 10 && e.isCompleteVictory)
    }

    @Test func growKeepsOtherMarksTopLeftAndResetsStacks() {
        var e = GameEngine()
        _ = e.place(at: 0)
        _ = e.place(at: 5)
        e.startNextRound(after: .userWin)
        #expect(e.size == 5)
        #expect(e.board[0] == .o && e.board[6] == .x)    // (1,1) は 5×5 で index 6
        #expect(e.board[24] == .empty)
        #expect(e.stacks == Array(repeating: 0, count: 25))
    }

    @Test func winningLinesCrumbleAndCountsStayEven() {
        var e = GameEngine()
        for c in [0, 5, 1, 6, 2, 7, 3, 9, 4, 10, 8, 13, 12] { _ = e.place(at: c) }
        e.startNextRound(after: .userWin)
        #expect(e.firstPlayer == .x && e.currentPlayer == .x)
        #expect(e.lineCount(.o) == 0)
        #expect(e.markCount(.x) <= e.markCount(.o))
        #expect(e.lastMove == nil && e.forbiddenCells.isEmpty && e.outcome() == nil)
    }

    @Test func thirdStackSealsTheCell() {
        // 3回目で封印。直前マスの制限が外れても置けない。
        var stacks = Array(repeating: 0, count: 16)
        stacks[5] = 2
        var marks = Array(repeating: Mark.empty, count: 16)
        marks[5] = .x
        var e = GameEngine(size: 4, marks: marks, stacks: stacks)
        #expect(MoveKind.of(5, in: e) == .seal)
        #expect(e.place(at: 5) == true)
        #expect(e.isSealed(5) && e.board[5] == .o)
        while e.lastMove == 5 { _ = e.place(at: e.legalCells[0]) }
        #expect(e.forbiddenCells.contains(5))
        #expect(e.place(at: 5) == false)
    }

    @Test func everyRandomRoundEndsOnEverySize() {
        var rng = SplitMix64(seed: 42)
        for size in 4...10 {
            for _ in 0..<20 {
                var e = GameEngine(size: size), moves = 0
                while !e.isRoundOver {
                    let l = e.legalCells
                    #expect(!l.isEmpty)
                    #expect(e.place(at: l[Int(rng.next() % UInt64(l.count))]) == true)
                    moves += 1
                }
                #expect(moves <= e.sealLimit * e.cellCount)
            }
        }
    }

    @Test func searchBoardMatchesEngine() {
        var rng = SplitMix64(seed: 9)
        for g in 0..<40 {
            var e = GameEngine(size: 4 + g % 7)
            var b = SearchBoard(e)
            while !e.isRoundOver {
                let l = e.legalCells
                #expect(l == b.legalMoves())
                let c = l[Int(rng.next() % UInt64(l.count))]
                _ = e.place(at: c)
                _ = b.make(c)
                let w: UInt8 = e.roundResult == nil ? 0 : (e.roundResult == .userWin ? 1 : 2)
                #expect(w == b.winner)
                if w == 0 { #expect(b.turn == (e.currentPlayer == .o ? 1 : 2)) }
            }
        }
    }

    @Test func engineSurvivesSaving() throws {
        var e = GameEngine()
        for c in [0, 4, 1, 5, 2, 0] { _ = e.place(at: c) }
        let back = try JSONDecoder().decode(GameEngine.self, from: JSONEncoder().encode(e))
        #expect(back == e)
    }

    @Test func resetSessionReturnsToFourByFour() {
        var e = GameEngine()
        for _ in 0..<2 { e.startNextRound(after: .userWin) }   // 6×6 へ
        #expect(e.size == 6)
        e.resetSession()
        #expect(e.size == 4 && e.cellCount == 16 && e.streak == 0)
        #expect(e.board.allSatisfy { $0 == .empty })
    }

    @Test func antiMirrorRejectsOpponentLastCell() {
        var e = GameEngine()
        #expect(e.place(at: 0) == true)
        #expect(e.forbiddenCells.contains(0))
        let before = e
        #expect(e.place(at: 0) == false)
        #expect(e == before)
    }

    @Test func restackAllowedWhenNotOpponentsLastCell() {
        var e = GameEngine()
        _ = e.place(at: 0)   // o
        _ = e.place(at: 1)   // x
        #expect(e.place(at: 0) == true)
        #expect(e.board[0] == .x)        // ○の上に○ → ×
    }

    @Test func singleLineDoesNotWin() {
        var e = GameEngine()
        // O が row0(0,1,2,3) のみ完成。1本では勝てない。
        for c in [0, 5, 1, 6, 2, 7, 3] { _ = e.place(at: c) }
        #expect(e.lineCount(.o) == 1)
        #expect(e.isRoundOver == false)
        #expect(e.outcome() == nil)
    }

    @Test func userWinsOnTwoLines() {
        var e = GameEngine()
        // O: row0{0,1,2,3} ＋ col0{0,4,8,12} の2ライン同時 → 勝ち
        for c in [0, 5, 1, 6, 2, 7, 3, 9, 4, 10, 8, 13, 12] { _ = e.place(at: c) }
        #expect(e.lineCount(.o) >= 2)
        #expect(e.outcome() == .userWin)
        #expect(e.moveCount == 13)
    }

    @Test func aiWinsOnTwoLines() {
        var e = GameEngine()
        // X: col3{3,7,11,15} ＋ row3{12,13,14,15} を15で同時完成 → userLoss
        for c in [0, 3, 1, 7, 2, 11, 4, 12, 5, 13, 6, 14, 8, 15] { _ = e.place(at: c) }
        #expect(e.outcome() == .userLoss)
        #expect(e.moveCount == 14)
    }

    @Test func resetSessionRestoresInitialState() {
        var e = GameEngine()
        for c in [0, 5, 1, 6, 2, 7, 3, 9, 4, 10, 8, 13, 12] { _ = e.place(at: c) }
        e.startNextRound(after: .userWin)
        e.resetSession()
        #expect(e.streak == 0)
        #expect(e.firstPlayer == .o)
        #expect(e.currentPlayer == .o)
        #expect(e.board.count == 16)
        #expect(e.board.allSatisfy { $0 == .empty })
        #expect(e.placers.allSatisfy { $0 == nil })
        #expect(e.lastMove == nil)
        #expect(e.outcome() == nil)
    }

    @Test func placersAndLastMoveTracked() {
        var e = GameEngine()
        _ = e.place(at: 0)
        #expect(e.placers[0] == .o)
        #expect(e.lastMove == 0)
        _ = e.place(at: 1)
        #expect(e.placers[1] == .x)
        #expect(e.lastMove == 1)
        #expect(e.placers[2] == nil)
    }

    @Test func earlyAlternationIsSingleMove() {
        var e = GameEngine()
        #expect(e.currentPlayer == .o && e.movesRemainingThisTurn == 1)
        _ = e.place(at: 0)
        #expect(e.currentPlayer == .x && e.movesRemainingThisTurn == 1)  // X は O と同数(1)へ
        _ = e.place(at: 4)
        #expect(e.currentPlayer == .o && e.movesRemainingThisTurn == 1)  // O は X+1 維持
    }

    @Test func turnLengthBalancesByCounts() {
        var e = GameEngine()
        // O0,X4,O1,X5,O2 → O3/X2、X が O(0) を奪取して O2/X3。
        for c in [0, 4, 1, 5, 2, 0] { _ = e.place(at: c) }
        #expect(e.board[0] == .x)
        #expect(e.markCount(.o) == 2)
        #expect(e.markCount(.x) == 3)
        #expect(e.currentPlayer == .o)
        // O は X+1=4 まで → 4-2 = 2 手
        #expect(e.movesRemainingThisTurn == 2)
    }

    @Test func consecutiveMoveCannotRepeatCell() {
        var e = GameEngine()
        for c in [0, 4, 1, 5, 2, 0] { _ = e.place(at: c) }
        #expect(e.currentPlayer == .o && e.movesRemainingThisTurn == 2)
        #expect(e.place(at: 8) == true)            // 1手目
        #expect(e.currentPlayer == .o && e.movesRemainingThisTurn == 1)
        #expect(e.place(at: 8) == false)           // 連続で同マス不可
        #expect(e.place(at: 9) == true)            // 別マスは可 → 手番交代
        #expect(e.currentPlayer == .x)
        #expect(e.movesRemainingThisTurn == 1)     // O4 vs X3 → X は1手で追いつき
    }

    @Test func sameCellOncePerTurnEvenNonConsecutive() {
        var e = GameEngine()
        for c in [0, 4, 1, 5] { _ = e.place(at: c) }   // O2 X2、O 手番（直前=5）
        #expect(e.place(at: 1) == true)                // 自分の O(1) を X 化 → O1 X3、O 継続
        #expect(e.currentPlayer == .o)
        #expect(e.place(at: 8) == true)                // O 1→2
        #expect(e.place(at: 9) == true)                // O 2→3、まだ O 手番
        #expect(e.currentPlayer == .o)
        // cell 1 はこの手番で既に置いた（直前=9 ではない）→ それでも不可
        #expect(e.forbiddenCells.contains(1))
        #expect(e.place(at: 1) == false)
        #expect(e.place(at: 8) == false)               // 8 もこの手番で既出 → 不可
        #expect(e.place(at: 10) == true)               // 新規マスは可 → O=4 で手番交代
        #expect(e.currentPlayer == .x)
    }

    @Test func placeRejectedAfterRoundOver() {
        var e = GameEngine()
        for c in [0, 5, 1, 6, 2, 7, 3, 9, 4, 10, 8, 13, 12] { _ = e.place(at: c) }  // 2ライン勝ち
        let before = e
        #expect(e.place(at: 1) == false)
        #expect(e == before)
    }
}

// MARK: - AIPlayer

struct AIPlayerTests {

    @Test func chooseMoveReturnsLegalCellAndAvoidsForbidden() {
        var e = GameEngine()
        _ = e.place(at: 5)
        #expect(e.forbiddenCells.contains(5))
        let m = AIPlayer.chooseMove(engine: e)
        #expect((0..<16).contains(m))
        #expect(!e.forbiddenCells.contains(m))
    }

    @Test func aiTakesTwoLineWin() {
        var e = GameEngine()
        // X: row3{12,13,14,15} 完成(1本) ＋ col0{0,4,?,12} に 0,4,12。
        // X 手番で 8 を置くと col0 完成＝2本同時 → 勝ち。
        for c in [1, 0, 2, 4, 3, 12, 5, 13, 6, 14, 9, 15, 10] { _ = e.place(at: c) }
        #expect(e.currentPlayer == .x)
        #expect(e.lineCount(.x) == 1)
        let m = AIPlayer.chooseMove(engine: e)
        var n = e
        _ = n.place(at: m)
        #expect(n.outcome() == .userLoss)
    }

    @Test func sameSeedSameMoveOnEveryFloor() {
        for o in Opponent.all {
            var e = GameEngine(size: o.size)
            for c in [3, 0, 7] { _ = e.place(at: c) }
            let a = AIPlayer.chooseMove(engine: e, profile: o.profile, seed: 5)
            #expect(a == AIPlayer.chooseMove(engine: e, profile: o.profile, seed: 5))
            #expect(!e.forbiddenCells.contains(a))
        }
    }
}

// MARK: - 今日の一局

struct DailyBoardTests {
    private func date(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }

    /// Game Center の「今日の一局」は日本時間の0時に切り替わる。盤面も同じ瞬間に替わること。
    @Test func boardChangesAtMidnightInJapan() {
        let before = DailyBoard(date: date("2027-01-02T14:59:59Z"))
        let after = DailyBoard(date: date("2027-01-02T15:00:00Z"))
        #expect(before.key == "2027-01-02" && before.number == 2)
        #expect(after.key == "2027-01-03" && after.number == 3)
    }

    @Test func boardIsFairAndRepeatable() {
        for d in 0..<100 {
            let b = DailyBoard(date: date("2027-01-01T03:00:00Z").addingTimeInterval(Double(d) * 86400))
            let e = b.makeEngine()
            #expect(e == b.makeEngine())
            #expect(e.markCount(.o) == 5 && e.markCount(.x) == 5 && e.currentPlayer == .o)
        }
    }
}

// MARK: - 記録

@MainActor
struct ProgressStoreTests {
    private func fresh() -> UserDefaults { UserDefaults(suiteName: "test.\(UUID().uuidString)")! }

    @Test func keepsOnlyFirstDailyWin() {
        let d = fresh(), p = ProgressStore(defaults: d)
        p.recordDaily("2027-01-01", won: false, log: [.place])
        p.recordDaily("2027-01-01", won: true, log: [.place, .capture])
        p.recordDaily("2027-01-01", won: true, log: [.place])
        let r = ProgressStore(defaults: d).daily["2027-01-01"]
        #expect(r?.attempts == 2 && r?.moves == 2)
    }

    @Test func dailyStreakSurvivesUntilTonight() {
        let p = ProgressStore(defaults: fresh())
        let today = Date()
        for back in 1...3 {
            p.recordDaily(DailyBoard(date: Calendar.current.date(byAdding: .day, value: -back, to: today)!).key,
                          won: true, log: [.place])
        }
        #expect(p.dailyStreak(today: today) == 3)
        p.recordDaily(DailyBoard(date: today).key, won: true, log: [.place])
        #expect(p.dailyStreak(today: today) == 4)
    }

    @Test func oldBestStreakIsKept() {
        let d = fresh(); d.set(9, forKey: "bestStreak")
        let p = ProgressStore(defaults: d)
        #expect(p.legacyBestStreak == 9 && p.bestFloor == 0)
        #expect(p.recordFloor(2) && !p.recordFloor(1) && p.bestFloor == 2)
        #expect(d.integer(forKey: "bestStreak") == 9)
    }

    @Test func towerResumesWhereItStopped() async throws {
        let p = ProgressStore(defaults: fresh())
        let a = GameViewModel(mode: .tower, progress: p, stepDelay: .zero, revealDelay: .zero)
        a.tap(5)
        for _ in 0..<200 where !a.isInputEnabled { try await Task.sleep(for: .milliseconds(20)) }
        #expect(a.isInputEnabled)
        let b = GameViewModel(mode: .tower, progress: p)
        #expect(b.engine == a.engine && b.log == [.place])
    }

    @Test func viewIsToldWhenInputComesBack() async throws {
        let m = GameViewModel(mode: .tower, progress: ProgressStore(defaults: fresh()),
                              stepDelay: .zero, revealDelay: .zero)
        // 画面と同じく「変化の通知が来たときだけ」読み直す。
        final class Seen { var enabled = true }
        let seen = Seen()
        func watch() {
            withObservationTracking { seen.enabled = m.isInputEnabled } onChange: {
                Task { @MainActor in watch() }
            }
        }
        watch()
        for i in [5, 0, 15] {
            m.tap(i)
            for _ in 0..<200 where !m.isInputEnabled { try await Task.sleep(for: .milliseconds(20)) }
            try await Task.sleep(for: .milliseconds(50))
            #expect(seen.enabled == m.isInputEnabled && seen.enabled)
        }
    }

    @Test func adsWaitForGraceAndInterval() {
        #expect(!Ads.shouldShow(finished: 3, sinceAd: 3, elapsed: 999))
        #expect(!Ads.shouldShow(finished: 9, sinceAd: 2, elapsed: 999))
        #expect(!Ads.shouldShow(finished: 9, sinceAd: 3, elapsed: 60))
        #expect(Ads.shouldShow(finished: 9, sinceAd: 3, elapsed: 180))
    }

    @Test func tutorialAnswersAreLegal() {
        for l in TutorialView.lessons { for a in l.answers { #expect(!l.engine.forbiddenCells.contains(a)) } }
        var win = TutorialView.lessons[2].engine
        _ = win.place(at: 12)
        #expect(win.outcome() == .userWin)
    }
}
