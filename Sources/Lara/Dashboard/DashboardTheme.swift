import SwiftUI

/// The dashboard's look: one calm accent, neutral surfaces, an 8-point rhythm. Colours follow light and dark.
enum Dash {
    static let accent = Color(red: 0.07, green: 0.55, blue: 0.60)
    static let gap: CGFloat = 8
    static let pad: CGFloat = 24
    static let radius: CGFloat = 12
    static let sidebarWidth: CGFloat = 208
}

/// A quiet card: a hairline border, no shadow.
struct Tile<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Dash.radius).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: Dash.radius).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
    }
}

/// Status is always an icon and a word, never colour alone.
struct StatusPill: View {
    enum Tone { case good, warn, quiet }
    let icon: String, text: String, tone: Tone
    var body: some View {
        Label(text, systemImage: icon)
            .font(.callout)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Capsule().fill(color.opacity(0.12)))
            .foregroundStyle(color)
    }
    private var color: Color { switch tone { case .good: Dash.accent; case .warn: .orange; case .quiet: .secondary } }
}
