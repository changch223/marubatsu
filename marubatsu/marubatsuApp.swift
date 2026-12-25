//
//  marubatsuApp.swift
//  marubatsu
//

import SwiftUI

@main
struct marubatsuApp: App {
    @State private var progress = ProgressStore.launch()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(progress)
                .preferredColorScheme(.dark)
                .tint(.white)
        }
    }
}

extension ProgressStore {
    /// UI テストは毎回まっさらな記録で始める。
    static func launch() -> ProgressStore {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-uitest") {
            let name = "uitest"
            let d = UserDefaults(suiteName: name)!
            d.removePersistentDomain(forName: name)
            let p = ProgressStore(defaults: d)
            if args.contains("-skiptutorial") { p.tutorialDone = true }
            if let i = args.firstIndex(of: "-floor"), let n = Int(args[i + 1]) { p.seedDemo(floor: n) }
            return p
        }
        #endif
        return ProgressStore()
    }

    #if DEBUG
    /// 撮影・UI テスト用に、途中の階まで進んだ対局を作る。
    private func seedDemo(floor: Int) {
        var e = GameEngine()
        var salt: UInt64 = 1
        while e.streak < floor {
            var t = e
            while !t.isRoundOver {
                let me = t.currentPlayer == .o
                t.place(at: AIPlayer.chooseMove(
                    engine: t,
                    profile: me ? .init(depth: 2, beam: 10, budget: 40_000, slip: 0.05)
                                : .init(depth: 1, beam: 8, budget: 5_000, slip: 0.6),
                    seed: salt))
            }
            salt += 1
            if t.outcome() == .userWin { e = t; e.startNextRound(after: .userWin) }
        }
        for k in 0..<14 where !e.isRoundOver {
            var n = e
            n.place(at: AIPlayer.chooseMove(engine: e, profile: .init(depth: 1, beam: 8, budget: 5_000, slip: 0.1),
                                            seed: UInt64(k)))
            if n.isRoundOver { break }
            e = n
        }
        recordFloor(floor)
        saveTower(.init(engine: e, seed: 1, log: []))
    }
    #endif
}
