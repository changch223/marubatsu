//
//  SettingsView.swift
//  marubatsu
//

import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var progress = progress
        NavigationStack {
            Form {
                Section {
                    Toggle("効果音", isOn: $progress.soundOn)
                    Toggle("振動", isOn: $progress.hapticsOn)
                }
                Section("記録") {
                    LabeledContent("塔の最高", value: "\(progress.bestFloor) / \(GameEngine.floors)")
                    LabeledContent("今日の一局の勝利", value: "\(progress.daily.values.filter { $0.moves != nil }.count)")
                    if progress.legacyBestStreak > 0 {
                        LabeledContent("旧ルールの最高連勝", value: "\(progress.legacyBestStreak)")
                    }
                }
                Section("プライバシー") {
                    if Ads.shared.needsPrivacyOptions {
                        Button("広告の同意を変更") { Task { await Ads.shared.presentPrivacyOptions() } }
                    }
                    Link("プライバシーポリシー",
                         destination: URL(string: "https://github.com/changch223/marubatsu/blob/main/PRIVACY.md")!)
                }
            }
            .tint(Theme.field)
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("閉じる") { dismiss() }.tint(.white) }
        }
    }
}

struct RulesView: View {
    @Environment(\.dismiss) private var dismiss
    private let rules: [LocalizedStringKey] = [
        "空きマスに置くと自分の印。相手の印に重ねると奪えます。自分の印に重ねると相手の印に変わります。",
        "自分の印を縦・横・斜めの端から端までそろえると1ライン。同時に2ラインで勝ちです。",
        "重ねられるのは1マス3回まで（7×7からは2回）。上限に達すると封印されて動きません。",
        "直前に置かれたマスと、同じ番で置いたマスには置けません。",
        "印の数で負けているときは、追いつくまで続けて置けます。",
        "打てるマスがなくなったら、ライン数、次にマスの数で判定。同数なら相手の勝ちです。",
        "勝つと盤が1段広がります。そろえたラインと同じ数の×は砕けて消え、残りは引き継ぎます。",
    ]

    var body: some View {
        NavigationStack {
            List(rules.indices, id: \.self) { Text(rules[$0]).padding(.vertical, 4) }
                .navigationTitle("ルール")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("閉じる") { dismiss() } }
        }
        .presentationDetents([.medium, .large])
    }
}
