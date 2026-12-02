import SwiftUI
import LaraMac

/// Lara's body: a glowing sphere that breathes when idle, pulses with your voice, swirls while she
/// thinks and ripples while she speaks.
struct OrbView: View {
    let state: LaraState
    let level: Float

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let base = min(size.width, size.height) * 0.30
                let r = base * radiusScale(t)

                // Outer glow.
                for i in stride(from: 4, through: 1, by: -1) {
                    let gr = r * (1 + CGFloat(i) * 0.22)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - gr, y: c.y - gr, width: gr * 2, height: gr * 2)),
                             with: .color(glow.opacity(0.07 * Double(5 - i))))
                }
                // Core.
                let core = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                ctx.fill(core, with: .radialGradient(Gradient(colors: [.white.opacity(0.95), glow, deep]),
                                                     center: CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.35), startRadius: 0, endRadius: r * 1.4))
                // Thinking swirl or speaking ripples.
                if state == .thinking {
                    for k in 0..<3 {
                        let a = t * 2.4 + Double(k) * 2.09
                        let p = CGPoint(x: c.x + cos(a) * r * 1.25, y: c.y + sin(a) * r * 1.25)
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(.white.opacity(0.8)))
                    }
                } else if state == .speaking {
                    for k in 0..<2 {
                        let phase = (t * 0.9 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                        let rr = r * (1 + phase * 0.9)
                        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                                   with: .color(glow.opacity(0.6 * (1 - phase))), lineWidth: 2)
                    }
                }
            }
        }
    }

    private var glow: Color {
        switch state {
        case .error: return Color(red: 0.95, green: 0.35, blue: 0.4)
        case .thinking: return Color(red: 0.55, green: 0.45, blue: 1.0)
        default: return Color(red: 0.25, green: 0.85, blue: 0.85)
        }
    }

    private var deep: Color { Color(red: 0.10, green: 0.12, blue: 0.35) }

    private func radiusScale(_ t: Double) -> CGFloat {
        switch state {
        case .listening: return 1 + CGFloat(min(level * 6, 0.35)) + 0.03 * sin(t * 3)
        case .speaking: return 1 + 0.05 * sin(t * 9)
        default: return 1 + 0.04 * sin(t * 1.6)
        }
    }
}
