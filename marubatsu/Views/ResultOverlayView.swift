//
//  ResultOverlayView.swift
//  marubatsu
//

import SwiftUI

struct ResultOverlayView: View {
    let model: GameViewModel
    let onPrimary: () -> Void
    let onHome: () -> Void

    private var won: Bool { model.phase == .won }

    var body: some View {
        ZStack {
            Theme.hole.opacity(0.72).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    title
                        .font(.largeTitle.weight(.heavy))
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("result")
                    if model.engine.decidedByCount {
                        Text("打てるマスがなくなり、ライン数とマスの数で判定").font(.footnote)
                    }
                    if model.isNewBest {
                        Label("自己ベスト更新", systemImage: "trophy.fill").font(.headline)
                    }
                    Text(model.comment)
                        .font(.body)
                        .multilineTextAlignment(.center)
                    Text(model.log.map(\.symbol).joined())
                        .font(.title3)
                        .multilineTextAlignment(.center)
                        .accessibilityLabel("あなたの手：\(model.log.count)手")
                    Text("○ 置いた　◎ 奪った　■ 封印した").font(.footnote)

                    if model.mode == .tower, won, !model.isConquered {
                        let next = Opponent.floor(forStreak: model.engine.streak + 1)
                        Text("次は\(next.size)×\(next.size)、相手は「\(next.name)」。盤が広がり、重ねた回数は0に戻ります。")
                            .font(.subheadline)
                            .multilineTextAlignment(.center)
                    }
                    VStack(spacing: 10) {
                        Button(action: onPrimary) { primaryLabel }
                            .buttonStyle(PrimaryButton())
                            .accessibilityIdentifier("primary")
                        ShareLink(item: model.shareText) {
                            Label("結果を共有", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(SecondaryButton())
                        Button("ホームへ", action: onHome).buttonStyle(SecondaryButton())
                    }
                }
                .foregroundStyle(.white)
                .padding(24)
                .frame(maxWidth: 420)
                .background(Theme.pit, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(20)
                .containerRelativeFrame(.vertical) { h, _ in h }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityAddTraits(.isModal)
    }

    @ViewBuilder private var title: some View {
        if model.isConquered { Text("塔を制覇！") }
        else if won { Text("\(model.log.count)手で勝ち！") }
        else { Text("負け") }
    }

    @ViewBuilder private var primaryLabel: some View {
        if model.mode == .tower {
            if won && !model.isConquered { Text("次の階へ") } else { Text("4×4から挑戦") }
        } else {
            Text("同じ盤面でもう一度")
        }
    }
}
