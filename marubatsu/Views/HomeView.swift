//
//  HomeView.swift
//  marubatsu
//

import SwiftUI

struct HomeView: View {
    enum Screen: Hashable { case tower, daily }

    @Environment(ProgressStore.self) private var progress
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [Screen] = []
    @State private var showTutorial = false
    @State private var showSettings = false
    @State private var today = DailyBoard(date: .now)

    private var towerFloor: Int { progress.savedTower?.engine.streak ?? 0 }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                GeometryReader { geo in
                    ScrollView {
                        VStack(spacing: 24) {
                            header
                            TowerView(current: towerFloor, best: progress.bestFloor)
                            VStack(spacing: 12) {
                                Button { path.append(.tower) } label: {
                                    progress.savedTower == nil ? Text("塔に挑む") : Text("続きから（\(towerFloor + 4)×\(towerFloor + 4)）")
                                }
                                .buttonStyle(PrimaryButton())
                                .accessibilityIdentifier("tower")
                                dailyButton
                            }
                            HStack(spacing: 10) {
                                small("遊び方", "graduationcap.fill") { showTutorial = true }
                                small("ランキング", "trophy.fill") {
                                    GameCenter.shared.isSignedIn ? GameCenter.shared.showLeaderboards()
                                                                 : GameCenter.shared.signIn()
                                }
                                small("設定", "gearshape.fill") { showSettings = true }
                            }
                        }
                        .padding(20)
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                if !showTutorial && progress.tutorialDone { AdBanner() }
            }
            .foregroundStyle(.white)
            .background(Theme.field.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Screen.self) { s in
                GameView(mode: s == .tower ? .tower : .daily(today), progress: progress)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
        .fullScreenCover(isPresented: $showTutorial, onDismiss: startServices) {
            TutorialView {
                let first = !progress.tutorialDone
                progress.tutorialDone = true
                showTutorial = false
                if first { path = [.tower] }
            }
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onAppear { if progress.tutorialDone { startServices() } else { showTutorial = true } }
        .onChange(of: scenePhase) { if scenePhase == .active, path.isEmpty { today = DailyBoard(date: .now) } }
        .onChange(of: path) { if path.isEmpty { today = DailyBoard(date: .now) } }
    }

    /// 同意画面とサインインは、最初の体験が終わってから出す。
    private func startServices() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uitest") { return }
        #endif
        Task {
            await Ads.shared.start()
            GameCenter.shared.signIn()
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            Text("MAX HARD マルバツ")
                .font(.system(.largeTitle, design: .rounded).weight(.black))
                .multilineTextAlignment(.center)
            Text("奪って、封じて、盤が育つ")
                .font(.headline)
        }
        .padding(.top, 12)
    }

    private var dailyButton: some View {
        let r = progress.daily[today.key]
        let streak = progress.dailyStreak(today: .now)
        return Button { path.append(.daily) } label: {
            VStack(spacing: 2) {
                Text("今日の一局 #\(today.number)")
                Group {
                    if let m = r?.moves { Text("\(m)手で勝利・\(streak)日連続") }
                    else if streak > 0 { Text("\(streak)日連続で勝利中") }
                    else { Text("毎日ひとつ、全員同じ盤面") }
                }
                .font(.footnote)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(SecondaryButton())
        .accessibilityIdentifier("daily")
    }

    private func small(_ title: LocalizedStringKey, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title3)
                Text(title).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(Theme.pit, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// 7つの階。大きい盤ほど上にある。
struct TowerView: View {
    let current: Int, best: Int

    var body: some View {
        VStack(spacing: 5) {
            ForEach(Opponent.all.reversed()) { o in
                let here = o.id == current, cleared = o.id < best
                HStack {
                    Text(verbatim: "\(o.size)×\(o.size)").monospacedDigit()
                    Spacer()
                    Text(o.name).lineLimit(1).minimumScaleFactor(0.7)
                    Image(systemName: cleared ? "checkmark.circle.fill" : (here ? "circle.circle.fill" : "circle"))
                }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(here ? Theme.ink : .white)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(here ? Color.white : Theme.pit.opacity(cleared ? 1 : 0.6),
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .padding(.horizontal, CGFloat(o.id) * 11)
                .accessibilityElement(children: .combine)
                .accessibilityValue(here ? Text("いまの階") : (cleared ? Text("突破済み") : Text(verbatim: "")))
            }
        }
    }
}
