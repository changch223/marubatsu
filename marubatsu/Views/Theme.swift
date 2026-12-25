//
//  Theme.swift
//  marubatsu
//

import SwiftUI

enum Theme {
    static let field = Color(red: 0.78, green: 0.11, blue: 0.15)
    static let pit = Color(red: 0.27, green: 0.03, blue: 0.05)
    static let hole = Color(red: 0.18, green: 0.015, blue: 0.035)
    static let ink = Color(red: 0.17, green: 0.02, blue: 0.03)
    static let blue = Color(red: 0.09, green: 0.27, blue: 0.78)
    static let cross = Color(red: 1, green: 0.38, blue: 0.40)
    static let glow = Color(red: 1, green: 0.85, blue: 0.45)
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 12)
            .background(.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
