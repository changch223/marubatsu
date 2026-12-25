//
//  GameView.swift
//  marubatsu
//

import SwiftUI

struct GameView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var model: GameViewModel
    @State private var showRules = false
    @State private var confirmRestart = false

    init(mode: GameViewModel.Mode, progress: ProgressStore) {
        _model = State(initialValue: GameViewModel(mode: mode, progress: progress))
    }

    var body: some View {
        VStack(spacing: 14) {
            bar
            opponentLine
            Spacer(minLength: 0)
            BoardView(cells: model.cells, isEnabled: model.isInputEnabled) { model.tap($0) }
                .frame(maxWidth: 620)
                .animation(.spring(duration: 0.5), value: model.engine.size)
            status
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.field.ignoresSafeArea())
        .accessibilityHidden(model.phase != .playing)
        .overlay {
            if model.phase != .playing {
                ResultOverlayView(model: model, onPrimary: primary, onHome: leave)
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.25), value: model.phase)
        .sheet(isPresented: $showRules) { RulesView() }
        .confirmationDialog("この対局をやめて、4×4からやり直しますか？",
                            isPresented: $confirmRestart, titleVisibility: .visible) {
            Button("やり直す", role: .destructive) { model.restart() }
            Button("続ける", role: .cancel) {}
        }
        .onAppear {
            model.onCue = { Feedback.shared.play($0, sound: progress.soundOn, haptics: progress.hapticsOn) }
            model.onFinish = finished
            model.start()
        }
        .onDisappear { model.stop() }
    }

    // MARK: - 部品

    private var bar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").frame(width: 44, height: 44)
            }
            .accessibilityLabel("ホームへ戻る")
            Spacer()
            Group {
                if case .daily(let b) = model.mode { Text("今日の一局 #\(b.number)") }
                else { Text("\(model.engine.size)×\(model.engine.size)　\(model.engine.streak)連勝中") }
            }
            .font(.headline)
            Spacer()
            Menu {
                Button("ルール", systemImage: "questionmark.circle") { showRules = true }
                Button("最初からやり直す", systemImage: "arrow.counterclockwise") {
                    if model.mode == .tower { confirmRestart = true } else { model.restart() }
                }
            } label: {
                Image(systemName: "ellipsis.circle").frame(width: 44, height: 44)
            }
            .accessibilityLabel("メニュー")
        }
        .font(.title3)
        .foregroundStyle(.white)
    }

    private var opponentLine: some View {
        VStack(spacing: 2) {
            if model.mode == .tower {
                Text(model.opponent.name).font(.title2.weight(.heavy))
                Text(model.opponent.greeting).font(.subheadline).opacity(0.9)
            } else {
                Text("全員同じ盤面。何手で勝てる？").font(.headline)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
    }

    private var status: some View {
        VStack(spacing: 4) {
            Group {
                if model.isAIThinking { Text("相手の番…") }
                else if model.movesLeft > 1 { Text("あなたの番：続けて\(model.movesLeft)手") }
                else if model.isInputEnabled { Text("あなたの番") }
                else { Text(verbatim: " ") }
            }
            .font(.title3.weight(.bold))
            .accessibilityIdentifier("status")
            Text("同じ印を縦・横・斜めに\(model.engine.size)個、2ラインで勝ち")
                .font(.footnote).opacity(0.9)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
    }

    // MARK: - 流れ

    private func finished(_ m: GameViewModel) {
        Ads.shared.gameFinished()
        switch m.mode {
        case .tower:
            if m.phase == .won { GameCenter.shared.submit(m.engine.streak + 1, to: GameCenter.towerID) }
        case .daily(let b):
            // 日付をまたいで終えた対局は、もう次の日のランキングになっているので送らない。
            if m.phase == .won, b == DailyBoard(date: .now), let r = progress.daily[b.key], r.log == m.log, let moves = r.moves {
                GameCenter.shared.submit(moves, to: GameCenter.dailyID)
            }
        }
    }

    private func primary() {
        if model.mode == .tower, model.phase == .won, !model.isConquered {
            model.climb()
        } else {
            Ads.shared.showIfDue(finished: progress.gamesFinished)
            model.restart()
        }
    }

    private func leave() {
        // 勝った直後に戻っても次の階から再開できるようにする。
        if model.mode == .tower, model.phase == .won, !model.isConquered { model.climb() }
        dismiss()
        Ads.shared.showIfDue(finished: progress.gamesFinished)
    }
}
