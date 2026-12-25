//
//  GameViewModel.swift
//  marubatsu
//
//  1局の進行。あなたの着手を即反映 → AI を1手ずつ → 決着ラインを見せる → 結果。
//

import Foundation
import Observation

@MainActor
@Observable
final class GameViewModel {

    enum Mode: Equatable { case tower, daily(DailyBoard) }
    enum Phase: Equatable { case playing, won, lost }
    /// 音と振動のきっかけ。
    enum Cue: Equatable { case place, capture, seal, line, win, lose, grow }

    let mode: Mode
    private(set) var engine: GameEngine
    private(set) var phase: Phase = .playing
    private(set) var isAIThinking = false
    private(set) var highlight: Set<Int> = []
    private(set) var log: [MoveKind] = []
    private(set) var isNewBest = false
    private(set) var comment = ""
    private(set) var cue: Cue = .place
    private(set) var cueCount = 0

    @ObservationIgnored private let progress: ProgressStore
    @ObservationIgnored private var seed: UInt64
    /// isInputEnabled が参照するので監視対象にする（外すと盤が固まって見える）。
    private var task: Task<Void, Never>?
    @ObservationIgnored private let stepDelay: Duration
    @ObservationIgnored private let revealDelay: Duration
    @ObservationIgnored var onCue: (Cue) -> Void = { _ in }
    @ObservationIgnored var onFinish: (GameViewModel) -> Void = { _ in }

    init(mode: Mode, progress: ProgressStore,
         stepDelay: Duration = .milliseconds(380),
         revealDelay: Duration = .milliseconds(1100)) {
        self.mode = mode
        self.progress = progress
        self.stepDelay = stepDelay
        self.revealDelay = revealDelay
        switch mode {
        case .daily(let board):
            engine = board.makeEngine()
            seed = board.seed
        case .tower:
            if let s = progress.savedTower {
                engine = s.engine; seed = s.seed; log = s.log
            } else {
                engine = GameEngine()
                seed = .random(in: 0 ... .max)
            }
        }
    }

    // MARK: - 表示用

    var opponent: Opponent { .floor(forStreak: engine.streak) }
    var isConquered: Bool { mode == .tower && phase == .won && engine.streak + 1 >= GameEngine.floors }
    var movesLeft: Int { isInputEnabled ? engine.movesRemainingThisTurn : 0 }

    var isInputEnabled: Bool {
        phase == .playing && !isAIThinking && task == nil
            && !engine.isRoundOver && engine.currentPlayer == .o
    }

    var cells: [CellDisplay] {
        let forbidden = engine.isRoundOver ? [] : engine.forbiddenCells
        return (0..<engine.cellCount).map { i in
            CellDisplay(id: i, mark: engine.board[i], stack: engine.stacks[i],
                        isSealed: engine.isSealed(i), isLastMove: engine.lastMove == i,
                        isWinning: highlight.contains(i), isForbidden: forbidden.contains(i))
        }
    }

    /// 結果カードの文章。場所は出さない。
    var shareText: String {
        let title: String
        switch mode {
        case .daily(let b): title = String(localized: "Max Hard マルバツ 今日の一局 #\(b.number)")
        case .tower: title = String(localized: "Max Hard マルバツ 連勝の塔 \(engine.size)×\(engine.size)")
        }
        let result = phase == .won ? String(localized: "\(log.count)手で勝ち")
                                   : String(localized: "\(log.count)手で負け")
        return [title, result, log.map(\.symbol).joined(), "https://apps.apple.com/app/id6770073535"]
            .joined(separator: "\n")
    }

    // MARK: - 操作

    /// 画面が出たとき。中断した対局が AI の番なら続きを打つ。
    func start() {
        guard phase == .playing, task == nil else { return }
        if engine.isRoundOver || engine.currentPlayer == .x { run() }
    }

    /// 画面を離れるとき。塔の途中経過は保存済み。
    func stop() {
        task?.cancel()
        task = nil
        isAIThinking = false
    }

    func tap(_ index: Int) {
        guard isInputEnabled, !engine.forbiddenCells.contains(index) else { return }
        play(index)
        run()
    }

    /// 勝った後、次の階へ。
    func climb() {
        guard mode == .tower, phase == .won, !isConquered else { return }
        engine.startNextRound(after: .userWin)
        highlight = []; log = []; comment = ""; isNewBest = false
        phase = .playing
        fire(.grow)
        saveTower()
        run(after: .milliseconds(700))
    }

    /// 最初から（塔は 4×4、今日の一局は同じ盤面）。
    func restart() {
        stop()
        highlight = []; log = []; comment = ""; isNewBest = false
        phase = .playing
        switch mode {
        case .daily(let b): engine = b.makeEngine()
        case .tower:
            engine = GameEngine()
            seed = .random(in: 0 ... .max)
            progress.saveTower(nil)
        }
    }

    // MARK: - 進行

    private func fire(_ c: Cue) {
        cue = c
        cueCount += 1
        onCue(c)
    }

    private func play(_ index: Int) {
        let mine = engine.currentPlayer == .o
        let kind = MoveKind.of(index, in: engine)
        let lines = max(engine.lineCount(.o), engine.lineCount(.x))
        guard engine.place(at: index) else { return }
        if mine { log.append(kind) }
        let made = max(engine.lineCount(.o), engine.lineCount(.x)) > lines
        fire(made ? .line : (kind == .seal ? .seal : (kind == .capture ? .capture : .place)))
        saveTower()
    }

    private func saveTower() {
        if mode == .tower { progress.saveTower(.init(engine: engine, seed: seed, log: log)) }
    }

    private func run(after delay: Duration = .zero) {
        guard task == nil else { return }
        task = Task { [weak self] in
            if delay > .zero { try? await Task.sleep(for: delay) }
            await self?.advance()
        }
    }

    private func advance() async {
        while !Task.isCancelled {
            if let outcome = engine.outcome() { await finish(outcome); return }
            guard engine.currentPlayer == .x else { task = nil; return }
            isAIThinking = true
            let e = engine, s = seed
            let profile: AIProfile
            if case .daily = mode { profile = DailyBoard.profile } else { profile = opponent.profile }
            // 軽い相手でも「考えて置いた」と分かる間を保つ。
            async let pause: Void? = try? Task.sleep(for: stepDelay)
            let move = await Task.detached(priority: .userInitiated) {
                AIPlayer.chooseMove(engine: e, profile: profile, seed: s)
            }.value
            _ = await pause
            if Task.isCancelled { return }
            isAIThinking = false
            play(move)
        }
    }

    private func finish(_ outcome: RoundOutcome) async {
        let won = outcome == .userWin
        if !engine.decidedByCount {
            highlight = Set(engine.completedLines(won ? .o : .x).flatMap { $0 })
        }
        fire(won ? .win : .lose)
        try? await Task.sleep(for: revealDelay)
        if Task.isCancelled { return }
        task = nil
        progress.countFinishedGame()
        switch mode {
        case .daily(let b): progress.recordDaily(b.key, won: won, log: log)
        case .tower:
            if won { isNewBest = progress.recordFloor(engine.streak + 1) }
            if !won || engine.streak + 1 >= GameEngine.floors { progress.saveTower(nil) }
        }
        comment = Commentator.fallback(won: won, byCount: engine.decidedByCount, log: log)
        phase = won ? .won : .lost
        onFinish(self)
        let facts = Commentator.Facts(opponent: opponent.name, won: won, size: engine.size,
                                      byCount: engine.decidedByCount, log: log)
        if let line = await Commentator.generate(facts), phase != .playing { comment = line }
    }
}
