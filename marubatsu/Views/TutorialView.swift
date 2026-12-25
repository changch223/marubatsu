//
//  TutorialView.swift
//  marubatsu
//
//  読まずに覚える体験問題。1問1タップ、正解するまで先へ進まない。
//

import SwiftUI

struct TutorialView: View {
    @Environment(ProgressStore.self) private var progress
    let onDone: () -> Void
    @State private var step = 0
    @State private var engine = TutorialView.lessons[0].engine
    @State private var solved = false
    @State private var missed = false

    struct Lesson {
        let text: LocalizedStringKey, done: LocalizedStringKey
        let engine: GameEngine
        let answers: Set<Int>
    }

    private static func board(_ s: String, stacks: [Int: Int] = [:]) -> GameEngine {
        let marks: [Mark] = s.map { $0 == "o" ? .o : ($0 == "x" ? .x : .empty) }
        return GameEngine(size: 4, marks: marks, stacks: (0..<16).map { stacks[$0] ?? 0 })
    }

    static let lessons: [Lesson] = [
        .init(text: "空いているマスに置いて、横一列を○でそろえよう",
              done: "1ライン完成。でも、まだ勝ちではありません。",
              engine: board("ooo.x.x..x......"), answers: [3]),
        .init(text: "×の上に置くと奪えます。左の列の×を奪おう",
              done: "奪った！ 相手の印は重ねるだけで自分のものに。",
              engine: board("o...x.x.o..xo..."), answers: [4]),
        .init(text: "2ライン同時で勝ち。1手で決めるなら、どこ？",
              done: "2ライン完成、あなたの勝ち！",
              engine: board("ooooox.xo.x.xx.."), answers: [12]),
        .init(text: "同じマスは3回まで。あと1回で封印できるマスを奪おう",
              done: "封印！ もう誰も動かせません。自分の○に重ねると×になるので注意。",
              engine: board(".x...oo..xx....o", stacks: [9: 2, 6: 1]), answers: [9]),
    ]

    private var lesson: Lesson { Self.lessons[step] }

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) {
                ForEach(Self.lessons.indices, id: \.self) { i in
                    Capsule().fill(.white.opacity(i <= step ? 1 : 0.35)).frame(height: 5)
                }
            }
            .accessibilityHidden(true)
            Spacer(minLength: 0)
            Text(solved ? lesson.done : lesson.text)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
                .frame(minHeight: 96)
                .fixedSize(horizontal: false, vertical: true)
            BoardView(cells: cells, isEnabled: !solved, hint: missed ? lesson.answers.first : nil, onTap: tap)
                .frame(maxWidth: 520)
            Spacer(minLength: 0)
            Button(action: next) {
                step + 1 < Self.lessons.count ? Text("次へ") : Text("塔に挑む")
            }
            .buttonStyle(PrimaryButton())
            .frame(maxWidth: 420)
            .opacity(solved ? 1 : 0)
            .disabled(!solved)
            .accessibilityIdentifier("next")
            Button("スキップ", action: onDone)
                .frame(minWidth: 88, minHeight: 44)
                .accessibilityIdentifier("skip")
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.field.ignoresSafeArea())
        .animation(.smooth(duration: 0.2), value: solved)
    }

    private var cells: [CellDisplay] {
        let win = solved ? Set(engine.completedLines(.o).flatMap { $0 }) : []
        return (0..<16).map { i in
            CellDisplay(id: i, mark: engine.board[i], stack: engine.stacks[i], isSealed: engine.isSealed(i),
                        isLastMove: engine.lastMove == i, isWinning: win.contains(i), isForbidden: engine.isSealed(i))
        }
    }

    private func tap(_ i: Int) {
        guard lesson.answers.contains(i) else { missed = true; return }
        let cue: [GameViewModel.Cue] = [.line, .capture, .win, .seal]
        engine.place(at: i)
        Feedback.shared.play(cue[step], sound: progress.soundOn, haptics: progress.hapticsOn)
        solved = true
    }

    private func next() {
        guard step + 1 < Self.lessons.count else { onDone(); return }
        step += 1
        engine = lesson.engine
        solved = false
        missed = false
    }
}
