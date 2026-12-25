//
//  BoardView.swift
//  marubatsu
//
//  盤面。○は白いタイル、×は黒いタイル。重ねるほど厚くなり、上限で「封印」。
//  持ち主は色・明るさ・記号の3つで分かる（色だけに頼らない）。
//

import SwiftUI

struct BoardView: View {
    let cells: [CellDisplay]
    let isEnabled: Bool
    var hint: Int?
    let onTap: (Int) -> Void

    private var n: Int { max(1, Int(Double(cells.count).squareRoot().rounded())) }

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height)
            let gap: CGFloat = n <= 5 ? 9 : (n <= 7 ? 6 : 4)
            let pad: CGFloat = n <= 6 ? 14 : 9
            let tile = (side - pad * 2 - gap * CGFloat(n - 1)) / CGFloat(n)
            VStack(spacing: gap) {
                ForEach(0..<n, id: \.self) { r in
                    HStack(spacing: gap) {
                        ForEach(0..<n, id: \.self) { c in
                            let cell = cells[r * n + c]
                            Button { onTap(cell.id) } label: {
                                TileView(cell: cell, size: tile, isHint: hint == cell.id)
                            }
                            .buttonStyle(TileButton())
                            .disabled(!isEnabled || cell.isForbidden)
                            .accessibilityIdentifier("cell\(cell.id)")
                            .accessibilityLabel(label(cell))
                            .accessibilityValue(value(cell))
                        }
                    }
                }
            }
            .padding(pad)
            .background(Theme.pit, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .contain)
    }

    private func label(_ cell: CellDisplay) -> Text {
        let row = cell.id / n + 1, col = cell.id % n + 1
        return switch cell.mark {
        case .o: Text("\(row)行\(col)列、まる")
        case .x: Text("\(row)行\(col)列、ばつ")
        case .empty: Text("\(row)行\(col)列、空き")
        }
    }

    private func value(_ cell: CellDisplay) -> Text {
        if cell.isWinning { return Text("勝利ライン") }
        if cell.isSealed { return Text("封印") }
        if cell.isForbidden { return Text("今は置けません") }
        return cell.stack > 0 ? Text("\(cell.stack)回重ねた") : Text(verbatim: "")
    }
}

/// 無効でも暗くしない（打てないマスの見せ方は TileView が決める）。
private struct TileButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.94 : 1)
    }
}

private struct TileView: View {
    let cell: CellDisplay
    let size: CGFloat
    let isHint: Bool

    private var radius: CGFloat { max(4, size * 0.16) }
    private var step: CGFloat { max(1.5, size * 0.055) }
    private var layers: Int { cell.mark == .empty ? 0 : max(1, cell.stack) }
    private var lift: CGFloat { CGFloat(max(0, layers - 1)) * step }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            shape.fill(Theme.hole)
            ForEach(0..<layers, id: \.self) { k in
                shape
                    .fill(cell.mark == .o ? Color(red: 0.72, green: 0.76, blue: 0.88)
                                          : Color(red: 0.43, green: 0.16, blue: 0.19))
                    .overlay(shape.strokeBorder(Theme.hole.opacity(0.5), lineWidth: 0.5))
                    .offset(y: step - CGFloat(k) * step)
            }
            if cell.mark != .empty {
                shape.fill(cell.mark == .o ? Color.white : Color(red: 0.09, green: 0.035, blue: 0.045))
                    .overlay { glyph.opacity(cell.isForbidden && !cell.isSealed ? 0.45 : 1) }
                    .overlay(alignment: .topTrailing) { badge }
                    .offset(y: -lift)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            if cell.isWinning || cell.isLastMove || isHint {
                shape.strokeBorder(cell.isWinning || isHint ? Theme.glow : .white.opacity(0.75),
                                   lineWidth: cell.isWinning || isHint ? max(2.5, size * 0.06) : max(1.5, size * 0.03))
                    .offset(y: -lift)
            }
        }
        .contentShape(Rectangle())
        .animation(.snappy(duration: 0.2), value: cell)
    }

    @ViewBuilder private var glyph: some View {
        if cell.mark == .o {
            Circle().stroke(Theme.blue, lineWidth: size * 0.12).padding(size * 0.25)
        } else {
            CrossShape().stroke(Theme.cross, style: .init(lineWidth: size * 0.12, lineCap: .round))
                .padding(size * 0.27)
        }
    }

    @ViewBuilder private var badge: some View {
        if cell.isSealed {
            Image(systemName: "lock.fill")
                .font(.system(size: max(7, size * 0.17), weight: .bold))
                .foregroundStyle(cell.mark == .o ? Theme.field : .white)
                .padding(size * 0.06)
        }
    }
}

struct CrossShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: r.origin); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.move(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        return p
    }
}
