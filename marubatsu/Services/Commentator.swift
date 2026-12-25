//
//  Commentator.swift
//  marubatsu
//
//  対局後の振り返りをひとこと。対応端末では Apple Intelligence（端末内）が書き、
//  使えないときは用意した文章を出す。着手には関与しない。
//

import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

nonisolated enum Commentator {
    struct Facts: Sendable {
        let opponent: String, won: Bool, size: Int, byCount: Bool, log: [MoveKind]
    }

    static func fallback(won: Bool, byCount: Bool, log: [MoveKind]) -> String {
        let captures = log.filter { $0 == .capture }.count
        switch (won, byCount) {
        case (true, true): return String(localized: "粘り勝ち。最後のマスまで読み切りました。")
        case (true, false):
            return captures * 2 >= log.count
                ? String(localized: "奪って奪って、つなげた。攻めの勝利です。")
                : String(localized: "静かに並べて、一気に2ライン。お見事。")
        case (false, true): return String(localized: "判定負け。封印するマスを先に選べると変わります。")
        case (false, false):
            return captures == 0
                ? String(localized: "×に重ねると奪えます。相手のラインを崩してみよう。")
                : String(localized: "相手の1本目が見えたら、すぐ奪って崩そう。")
        }
    }

    static func generate(_ f: Facts) async -> String? {
        #if canImport(FoundationModels)
        guard #available(iOS 26.0, *) else { return nil }
        let model = SystemLanguageModel.default
        guard case .available = model.availability, model.supportsLocale() else { return nil }
        let ja = Locale.current.language.languageCode == .japanese
        let session = LanguageModelSession(instructions: """
            You are \(f.opponent), a proud but friendly rival in a stacking tic-tac-toe game. \
            After a match you say ONE short sentence to the player about how it went. \
            Use only the facts given. No advice about specific cells. No emoji. \
            Write in \(ja ? "Japanese, at most 40 characters" : "English, at most 12 words").
            """)
        let prompt = """
            Result: the player \(f.won ? "WON" : "LOST")\(f.byCount ? " by final count" : ""). \
            Board \(f.size)x\(f.size). The player made \(f.log.count) moves, \
            \(f.log.filter { $0 == .capture }.count) captures, \
            \(f.log.filter { $0 == .seal }.count) seals.
            """
        guard let text = try? await session.respond(to: prompt).content
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty, text.count <= 90 else { return nil }
        return text
        #else
        return nil
        #endif
    }
}
