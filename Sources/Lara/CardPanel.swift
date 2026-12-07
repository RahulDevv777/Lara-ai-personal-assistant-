import AppKit
import SwiftUI
import LaraCore

/// The one card, in its own window beside the bubble. It never takes the keyboard from the app in front.
@MainActor
final class CardPanel: CardShower {
    /// Lara's bubble, so the card sits beside it.
    weak var bubble: NSWindow?
    private var panel: OverlayPanel?

    func show(_ card: Card) async -> Bool {
        hide()
        let mouse = NSEvent.mouseLocation
        let beside = bubble.flatMap { $0.isVisible ? $0.frame : nil }
        guard let screen = (beside.flatMap { b in NSScreen.screens.first { $0.frame.intersects(b) } }
                            ?? NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main)?.visibleFrame else { return false }
        func window(scrolling: CGFloat?) -> OverlayPanel {
            OverlayPanel(content: CardView(card: card, scrollHeight: scrolling) { [weak self] in self?.hide() })
        }
        var p = window(scrolling: nil)
        guard var size = p.contentView?.fittingSize, size.width > 0, size.height > 0 else { return false }
        // Taller than the screen: the title and ✕ stay put and the rest scrolls.
        if size.height > screen.height - 16 {
            p = window(scrolling: screen.height - 140)
            guard let fitted = p.contentView?.fittingSize, fitted.height > 0, fitted.height <= screen.height - 16 else { return false }
            size = fitted
        }
        p.becomesKeyOnlyIfNeeded = true
        // Left of the bubble (or where it would be), kept wholly on that screen.
        let right = beside?.minX ?? screen.maxX - 426
        let x = max(screen.minX + 8, min(right - size.width, screen.maxX - size.width - 8))
        let y = max(screen.minY + 8, min(beside.map { $0.minY + 8 } ?? screen.minY + 24, screen.maxY - size.height - 8))
        p.setFrame(NSRect(x: x, y: y, width: size.width, height: size.height), display: true)
        p.orderFrontRegardless()
        panel = p
        return true
    }

    func hide() {
        panel?.orderOut(nil)
        panel = nil
    }
}

struct CardView: View {
    let card: Card
    /// Set when the card is too tall for the screen.
    var scrollHeight: CGFloat?
    var close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(verbatim: card.title).font(.headline)
                Spacer(minLength: 8)
                Button(action: close) { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
            }
            if let h = scrollHeight {
                ScrollView { entries }.frame(height: h)
            } else {
                entries
            }
            if let f = card.footer { Text(verbatim: f).font(.callout.weight(.semibold)) }
        }
        .padding(12)
        .frame(width: 360, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var entries: some View {
        switch card.kind {
        case .table: table
        case .bars, .parts: bars
        case .timeline: timeline
        case .maths: sums
        }
    }

    private func words(_ s: String) -> some View { Text(verbatim: s).font(.callout).fixedSize(horizontal: false, vertical: true) }

    private var table: some View {
        Grid(alignment: .topLeading, horizontalSpacing: 10, verticalSpacing: 6) {
            GridRow { ForEach(Array(card.header.enumerated()), id: \.offset) { words($0.element).fontWeight(.semibold).foregroundStyle(.secondary) } }
            Divider()
            ForEach(Array(card.rows.enumerated()), id: \.offset) { row in
                GridRow { ForEach(Array(row.element.enumerated()), id: \.offset) { words($0.element) } }
            }
        }
    }

    private var bars: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(zip(card.rows, card.lengths).enumerated()), id: \.offset) { item in
                let (row, length) = item.element
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .top) {
                        words(row[0])
                        Spacer(minLength: 8)
                        words(row.dropFirst().joined(separator: "  ·  "))
                    }
                    GeometryReader { space in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.primary.opacity(0.1))
                            Capsule().fill(Color.accentColor).frame(width: space.size.width * length)
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
    }

    private var timeline: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(card.rows.enumerated()), id: \.offset) { row in
                HStack(alignment: .top, spacing: 8) {
                    words(row.element[0]).fontWeight(.semibold).frame(width: 90, alignment: .trailing)
                    Circle().fill(Color.accentColor).frame(width: 8, height: 8).padding(.top, 4)
                    words(row.element[1])
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var sums: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(card.rows.enumerated()), id: \.offset) { row in
                VStack(alignment: .leading, spacing: 2) {
                    if !row.element[0].isEmpty { words(row.element[0]).foregroundStyle(.secondary) }
                    words("\(row.element[1]) = \(row.element[2])").monospacedDigit()
                }
            }
        }
    }
}
