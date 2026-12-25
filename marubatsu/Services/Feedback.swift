//
//  Feedback.swift
//  marubatsu
//
//  効果音と振動。音は .ambient なので消音スイッチと再生中の音楽を尊重する。
//

import AVFoundation
import UIKit

@MainActor
final class Feedback {
    static let shared = Feedback()
    private var players: [String: AVAudioPlayer] = [:]
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for name in ["place", "capture", "seal", "line", "win", "lose", "grow"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { continue }
            players[name] = try? AVAudioPlayer(contentsOf: url)
            players[name]?.prepareToPlay()
        }
    }

    func play(_ cue: GameViewModel.Cue, sound: Bool, haptics: Bool) {
        if sound, let p = players["\(cue)"] {
            p.currentTime = 0
            p.play()
        }
        guard haptics else { return }
        switch cue {
        case .place: light.impactOccurred()
        case .capture: rigid.impactOccurred()
        case .seal, .line, .grow: heavy.impactOccurred()
        case .win: notice.notificationOccurred(.success)
        case .lose: notice.notificationOccurred(.warning)
        }
    }
}
