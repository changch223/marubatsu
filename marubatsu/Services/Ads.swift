//
//  Ads.swift
//  marubatsu
//
//  AdMob。方針:
//  ・追跡（ATT）はしない。常に非パーソナライズ広告を要求する
//  ・EEA/英国などでは UMP の同意を得てから読み込む
//  ・対局中と体験問題には出さない。全画面広告は対局を終えて離れるときだけ
//  ID は Config/AdMob-*.xcconfig → Info.plist。空なら広告なしで動く。
//

import GoogleMobileAds
import Observation
import SwiftUI
import UserMessagingPlatform

@MainActor
@Observable
final class Ads: NSObject {
    static let shared = Ads()

    private(set) var isReady = false
    private(set) var needsPrivacyOptions = false

    @ObservationIgnored private var interstitial: InterstitialAd?
    @ObservationIgnored private var lastShown = Date()
    @ObservationIgnored private var gamesSinceAd = 0
    @ObservationIgnored private var started = false

    nonisolated static let graceGames = 3
    nonisolated static let gamesPerAd = 3
    nonisolated static let minInterval: TimeInterval = 180

    static func id(_ key: String) -> String? {
        guard let s = Bundle.main.object(forInfoDictionaryKey: key) as? String, !s.isEmpty else { return nil }
        return s
    }
    static var bannerID: String? { id("AdMobBannerID") }
    private static var interstitialID: String? { id("AdMobInterstitialID") }

    /// 全画面広告を出してよいか。
    nonisolated static func shouldShow(finished: Int, sinceAd: Int, elapsed: TimeInterval) -> Bool {
        finished > graceGames && sinceAd >= gamesPerAd && elapsed >= minInterval
    }

    func start() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-noads") { return }
        #endif
        guard !started, Self.bannerID != nil || Self.interstitialID != nil else { return }
        started = true
        let info = ConsentInformation.shared
        try? await info.requestConsentInfoUpdate(with: RequestParameters())
        try? await ConsentForm.loadAndPresentIfRequired(from: UIApplication.topController)
        needsPrivacyOptions = info.privacyOptionsRequirementStatus == .required
        guard info.canRequestAds else { started = false; return }
        MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
        MobileAds.shared.requestConfiguration.maxAdContentRating = .general
        await MobileAds.shared.start()
        isReady = true
        await loadInterstitial()
    }

    func presentPrivacyOptions() async {
        try? await ConsentForm.presentPrivacyOptionsForm(from: UIApplication.topController)
    }

    static func request() -> Request {
        let r = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1"]
        r.register(extras)
        return r
    }

    private func loadInterstitial() async {
        guard isReady, let id = Self.interstitialID else { return }
        interstitial = try? await InterstitialAd.load(with: id, request: Self.request())
    }

    func gameFinished() { gamesSinceAd += 1 }

    /// 結果画面を離れるときに呼ぶ。
    func showIfDue(finished: Int) {
        guard let ad = interstitial, let top = UIApplication.topController,
              Self.shouldShow(finished: finished, sinceAd: gamesSinceAd,
                              elapsed: Date().timeIntervalSince(lastShown)) else { return }
        interstitial = nil
        gamesSinceAd = 0
        lastShown = Date()
        ad.present(from: top)
        Task { await loadInterstitial() }
    }
}

/// ホームと結果画面の下に置くバナー。
struct AdBanner: View {
    var body: some View {
        if Ads.shared.isReady, let id = Ads.bannerID {
            GeometryReader { g in
                BannerContainer(id: id, width: g.size.width)
            }
            .frame(height: 60)
            .accessibilityLabel(Text("広告"))
        }
    }
}

private struct BannerContainer: UIViewRepresentable {
    let id: String, width: CGFloat

    func makeUIView(context: Context) -> BannerView {
        let v = BannerView(adSize: inlineAdaptiveBanner(width: width, maxHeight: 60))
        v.adUnitID = id
        v.load(Ads.request())
        return v
    }
    func updateUIView(_ v: BannerView, context: Context) {}
}
