import AppKit
import SwiftUI
import LaraCore

/// Lara's drawing board: a large slate in the middle of the screen where she draws while she explains.
/// It stays after she stops talking, until it's closed or a new drawing takes its place; it never takes the keyboard.
@MainActor
final class SketchBoard: SketchShower {
    var look: @MainActor () -> Look = { .calm }
    private var panel: OverlayPanel?

    nonisolated func show(_ sketch: Sketch) async -> Bool { await put(sketch) }
    nonisolated func close() async { await MainActor.run { self.hide() } }

    private func put(_ sketch: Sketch) -> Bool {
        hide()
        let plan = SketchLayout.plan(sketch)
        let mouse = NSEvent.mouseLocation
        guard let screen = (NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main)?.visibleFrame else { return false }
        let p = OverlayPanel(content: SketchBoardView(sketch: sketch, plan: plan, style: InkStyle.of(look())) { [weak self] in self?.hide() })
        guard let size = p.contentView?.fittingSize, size.width > 0, size.height > 0, size.height <= screen.height - 16 else { return false }
        p.becomesKeyOnlyIfNeeded = true
        let x = screen.midX - size.width / 2
        let y = min(screen.maxY - size.height - 24, max(screen.minY + 24, screen.midY - size.height / 2 + 40))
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

struct SketchBoardView: View {
    let sketch: Sketch
    let plan: SketchPlan
    let style: InkStyle
    var close: () -> Void

    @State private var start = Date()
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var calm
    private var pacing: SketchPacing { SketchPacing(says: plan.says) }
    private let graphite = Color(white: 0.88)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 60, paused: calm || Date().timeIntervalSince(start) > pacing.total + 2)) { tl in
            let t = calm ? 999 : tl.date.timeIntervalSince(start)
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: sketch.title).font(.system(size: 24, weight: .medium, design: .serif)).foregroundStyle(style.ink)
                    Spacer(minLength: 16)
                    Button(action: close) {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(style.dim)
                            .frame(width: 24, height: 24).background(Circle().fill(style.faint))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                InkLine(progress: calm ? 1 : inkEase(t / 0.8)).stroke(style.accent.opacity(0.7), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                    .inkGlow(style.accent, 3).frame(width: 64, height: 2)
                Canvas { ctx, _ in draw(&ctx, t) }
                    .frame(width: plan.size.width, height: plan.size.height)
            }
            .padding(EdgeInsets(top: 22, leading: 26, bottom: 26, trailing: 24))
            .background {
                let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(Color(red: 0.035, green: 0.035, blue: 0.05).opacity(0.86))
                    shape.stroke(style.faint, lineWidth: 1)
                    shape.trim(from: 0, to: calm ? 1 : inkEase(t / 1.4)).stroke(style.accent.opacity(0.4), lineWidth: 1).inkGlow(style.accent, 3)
                }
            }
            .environment(\.colorScheme, .dark)
        }
        .fixedSize()
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown ? 1 : 0.985)
        .onAppear {
            start = Date()
            withAnimation(.easeOut(duration: 0.3)) { shown = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(verbatim: sketch.title))
    }

    private func font(_ s: SketchMark.Style) -> Font {
        switch s {
        case .label: .system(size: 14, weight: .medium, design: .rounded)
        case .heading: .system(size: 16, weight: .semibold, design: .serif)
        case .note: .system(size: 12, weight: .regular, design: .rounded)
        case .small: .system(size: 11, weight: .medium, design: .rounded)
        case .mono: .system(size: 13, weight: .regular, design: .monospaced)
        case .dim: .system(size: 11, weight: .regular, design: .monospaced)
        }
    }

    private func draw(_ ctx: inout GraphicsContext, _ t: TimeInterval) {
        let speaking = calm ? nil : pacing.speaking(at: t)
        var monoLine = 0
        let monoCount = plan.marks.filter { if case .text(_, _, .mono, _) = $0.shape { return true }; return false }.count
        // A faint dot grid, like a sketchbook page.
        var dots = Path()
        for x in stride(from: CGFloat(6), to: plan.size.width, by: 24) {
            for y in stride(from: CGFloat(6), to: plan.size.height, by: 24) { dots.addEllipse(in: CGRect(x: x, y: y, width: 1.4, height: 1.4)) }
        }
        ctx.fill(dots, with: .color(.white.opacity(0.06)))
        // Highlighter swipes go under everything, growing left to right.
        for m in plan.marks {
            guard case .wash(let r) = m.shape else { continue }
            let p = calm ? 1 : inkEase(pacing.progress(m.step, at: t))
            guard p > 0 else { continue }
            ctx.fill(Path(roundedRect: CGRect(x: r.minX, y: r.minY, width: r.width * p, height: r.height), cornerRadius: 5),
                     with: .color(style.accent.opacity(speaking == m.step ? 0.24 : 0.13)))
        }
        for (i, m) in plan.marks.enumerated() {
            let p = calm ? 1 : pacing.progress(m.step, at: t)
            let isMono: Bool = { if case .text(_, _, .mono, _) = m.shape { return true }; return false }()
            defer { if isMono { monoLine += 1 } }
            guard p > 0 else { continue }
            let lit = m.accent || speaking == m.step
            let color = lit ? style.accent : graphite
            let seed = i &* 7 &+ 3
            switch m.shape {
            case .wash: continue
            case .text(let words, let r, let s, let centered):
                var shown = words
                var alpha = min(1, max(0, (p - 0.25) / 0.6))
                if isMono {
                    // Code types itself out, line after line.
                    let f = min(1, max(0, p * Double(monoCount) - Double(monoLine)))
                    shown = String(words.prefix(Int((Double(words.count) * f).rounded(.up))))
                    alpha = f > 0 ? 1 : 0
                }
                guard alpha > 0, !shown.isEmpty else { continue }
                let tint: Color = switch s {
                case .note, .small: Color(white: 0.72)
                case .dim: Color(white: 0.4)
                default: lit && (m.accent || s == .heading) ? style.accent : Color(white: 0.94)
                }
                let text = ctx.resolve(Text(verbatim: shown).font(font(s)).foregroundColor(tint))
                let fit = text.measure(in: CGSize(width: r.width, height: .greatestFiniteMagnitude))
                let box = CGRect(x: centered ? r.midX - fit.width / 2 : r.minX, y: centered ? r.midY - fit.height / 2 : r.minY,
                                 width: fit.width, height: fit.height)
                var c = ctx
                c.opacity = alpha
                if isMono { c.draw(Text(verbatim: shown).font(font(s)).foregroundColor(tint), in: CGRect(x: r.minX, y: r.minY, width: r.width + 40, height: r.height)) }
                else { c.draw(text, in: box) }
            default:
                let (path, head, dashed) = shape(m.shape, seed: seed)
                let e = inkEase(p)
                let drawn = path.trimmedPath(from: 0, to: e)
                let stroke = StrokeStyle(lineWidth: lit ? 1.9 : 1.6, lineCap: .round, lineJoin: .round, dash: dashed ? [5, 6] : [])
                if case .box(let r) = m.shape, e > 0.85 {
                    ctx.fill(Path(roundedRect: r.insetBy(dx: 1, dy: 1), cornerRadius: 3), with: .color((lit ? style.accent : .white).opacity(0.045 * (e - 0.85) / 0.15)))
                }
                ctx.drawLayer { l in
                    if lit { l.addFilter(.shadow(color: style.accent.opacity(0.75), radius: 4)) }
                    l.stroke(drawn, with: .color(color), style: stroke)
                    // The pencil's second, lighter pass.
                    l.stroke(drawn.applying(CGAffineTransform(translationX: 0.7, y: 0.6)), with: .color(color.opacity(0.28)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, dash: dashed ? [5, 6] : []))
                    if let head, e > 0.92 {
                        l.opacity = (e - 0.92) / 0.08
                        l.stroke(head, with: .color(color), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
                    }
                }
            }
        }
    }

    private func shape(_ s: SketchMark.Shape, seed: Int) -> (Path, Path?, Bool) {
        switch s {
        case .box(let r): return (Pencil.box(r, seed: seed), nil, false)
        case .ellipse(let r): return (Pencil.ellipse(r, seed: seed), nil, false)
        case .prop(let name, let r): return (SketchProps.path(name, in: r, seed: seed), nil, false)
        case .path(let pts, let curved, let arrow, let dashed):
            let path = curved ? Pencil.curve(pts, seed: seed) : Pencil.line(pts, seed: seed, wobble: 0.7)
            let head: Path? = arrow && pts.count >= 2 ? Pencil.head(pts[pts.count - 1], from: curved ? pts[pts.count - 2] : pts[pts.count - 2], seed: seed + 5) : nil
            return (path, head, dashed)
        case .text, .wash: return (Path(), nil, false)
        }
    }
}
