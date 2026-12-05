import SwiftUI
import LaraMac

/// What floats on screen: the orb, what Lara heard, her answer as it arrives, what she's doing, a yes/no
/// card when she needs one, and a box to type to her.
struct OverlayView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var lara: TurnCoordinator
    @ObservedObject var confirmer: OverlayConfirmer
    @State private var typed = ""

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                if let s = model.status { Text(s).font(.caption).foregroundStyle(.secondary) }
                if let n = model.agentNews.notice { Text(n).font(.caption.weight(.semibold)) }
                if lara.state == .listening && lara.reply.isEmpty {
                    Text("I'm listening. Tap Right Shift to turn me off.").font(.caption).foregroundStyle(.secondary)
                }
                if !lara.heard.isEmpty {
                    Text(lara.heard).font(.callout).foregroundStyle(.secondary).lineLimit(2)
                }
                if !lara.reply.isEmpty || lara.state == .thinking {
                    ScrollView {
                        Text(lara.reply.isEmpty ? "…" : lara.reply)
                            .font(.system(size: 15))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .frame(maxHeight: 150)
                }
                if case .error(let e) = lara.state { Text(e).font(.callout).foregroundStyle(.red) }
                if !lara.chips.isEmpty {
                    HStack { ForEach(Array(lara.chips.suffix(4).enumerated()), id: \.offset) { Text($0.element).font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(.white.opacity(0.12), in: Capsule()) } }
                }
                if let q = confirmer.question {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(q).font(.callout.weight(.semibold))
                        HStack {
                            Button("Allow") { confirmer.answer(true) }.keyboardShortcut(.defaultAction)
                            Button("No") { confirmer.answer(false) }
                        }
                    }
                    .padding(8).background(.orange.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
                }
                TextField("Type to \(model.config.persona.name)…", text: $typed)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        let t = typed; typed = ""
                        Task { await lara.submitTyped(t) }
                    }
            }
            .padding(12)
            .frame(width: 300)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(alignment: .topTrailing) {
                Button { lara.dismiss() } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain).padding(6)
            }

            OrbView(state: lara.state, level: lara.level)
                .frame(width: 84, height: 84)
                .onTapGesture {
                    if lara.state == .idle { lara.summon() } else { Task { await lara.stopTalking() } }
                }
        }
        .padding(8)
    }
}

/// Says when its content wants another size.
private final class ResizingHost<Content: View>: NSHostingView<Content> {
    var resized: (@MainActor () -> Void)?
    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        // After the layout that is under way, so the new size can be measured.
        DispatchQueue.main.async { [weak self] in self?.resized?() }
    }
}

/// A floating panel above every app and Space, never in screenshots.
final class OverlayPanel: NSPanel {
    /// Only the intrinsic size measures after being off screen; with `preferredContentSize` it is 0 by 0 (BUG-44).
    /// `growsUp`: the panel follows its content's size, keeping its bottom-right corner where it is.
    init(content: some View, growsUp: Bool = false) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 420, height: 320),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        sharingType = .none
        hidesOnDeactivate = false
        let host = ResizingHost(rootView: content)
        host.sizingOptions = .intrinsicContentSize
        if growsUp { host.resized = { [weak self] in self?.refit() } }
        contentView = host
    }

    private func refit() {
        guard let size = contentView?.fittingSize, size != frame.size else { return }
        setFrame(NSRect(x: frame.maxX - size.width, y: frame.minY, width: size.width, height: size.height), display: true)
    }

    override var canBecomeKey: Bool { true }

    /// Top-right of the main screen, for the agents' corner.
    func placeTop() {
        guard let f = (NSScreen.screens.first ?? NSScreen.main)?.visibleFrame else { return }
        let size = contentView?.fittingSize ?? frame.size
        setFrame(NSRect(x: f.maxX - size.width - 12, y: f.maxY - size.height - 12, width: size.width, height: size.height), display: true)
    }

    /// Bottom-right of the screen the mouse is on.
    func place() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let f = screen?.visibleFrame else { return }
        let size = contentView?.fittingSize ?? frame.size
        setFrame(NSRect(x: f.maxX - size.width - 16, y: f.minY + 16, width: size.width, height: size.height), display: true)
    }
}
