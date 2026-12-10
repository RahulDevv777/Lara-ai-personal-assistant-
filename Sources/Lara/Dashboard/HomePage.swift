import AVFoundation
import LaraCore
import LaraMac
import SwiftUI

struct HomePage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var lara: TurnCoordinator
    @ObservedObject var confirmer: OverlayConfirmer
    @State private var today: DaySummary?
    @State private var recent: [HistoryRow] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(greeting).font(.system(size: 28, weight: .semibold))
                    Text("Here is how Lara is doing.").foregroundStyle(.secondary)
                }
                if let q = confirmer.question {
                    Tile {
                        Label("She is waiting for your answer: \(q)", systemImage: "hand.raised")
                    }
                }
                HStack(spacing: 8) {
                    StatusPill(icon: stateIcon, text: stateText, tone: stateTone)
                    StatusPill(icon: micOK ? "mic" : "mic.slash", text: micOK ? "Microphone on" : "Microphone needs permission", tone: micOK ? .good : .warn)
                    StatusPill(icon: "link", text: connectedText, tone: .quiet)
                    Spacer(minLength: 0)
                }
                HStack(spacing: 16) {
                    stat("Requests today", today?.requests)
                    stat("Things she did", today?.actions)
                    stat("Didn't work", today?.failed)
                }
                Tile {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Her brain").font(.callout).foregroundStyle(.secondary)
                        Text(model.config.routing.main?.description ?? "Not chosen yet").font(.body.monospaced())
                    }
                }
                if !model.watchList.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Keeping an eye on").font(.headline)
                        Tile {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(model.watchList, id: \.id) { w in
                                    HStack(alignment: .firstTextBaseline) {
                                        Image(systemName: w.kind == .mail ? "envelope" : w.kind == .web ? "globe" : "macwindow")
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(w.what)
                                            Text(Self.caption(w))
                                                .font(.caption).foregroundStyle(w.paused || w.signIn != nil || w.missed > 0 ? .orange : .secondary)
                                        }
                                        Spacer()
                                        Button("Stop") { model.stopWatch(w.id) }
                                    }
                                }
                            }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recent").font(.headline)
                    if recent.isEmpty {
                        Text("Nothing yet. Talk to her and it will show up here.").foregroundStyle(.secondary)
                    } else {
                        Tile { HistoryList(rows: recent) }
                    }
                }
            }
            .padding(Dash.pad)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    private func refresh() async {
        guard let log = model.activity else { return }
        let start = Calendar.current.startOfDay(for: Date())
        today = try? await log.summary(since: start)
        recent = (try? await log.history(limit: 6)) ?? []
    }

    private func stat(_ label: String, _ n: Int?) -> some View {
        Tile {
            VStack(alignment: .leading, spacing: 4) {
                Text(n.map(String.init) ?? "–").font(.system(size: 34, weight: .semibold, design: .rounded)).monospacedDigit()
                Text(label).font(.callout).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? "Good morning." : h < 18 ? "Good afternoon." : "Good evening."
    }
    private var micOK: Bool { AVCaptureDevice.authorizationStatus(for: .audio) == .authorized }
    private var connectedText: String {
        let n = model.config.connections.count
        return n == 0 ? "No connections" : "\(n) connected"
    }
    private var stateText: String {
        switch lara.state {
        case .hidden, .idle: "Ready"
        case .listening: "Listening"
        case .thinking: "Thinking"
        case .speaking: "Speaking"
        case .error: "Needs attention"
        }
    }
    private var stateIcon: String {
        if case .error = lara.state { return "exclamationmark.triangle" }
        return lara.state == .listening ? "waveform" : "checkmark.circle"
    }
    private var stateTone: StatusPill.Tone { if case .error = lara.state { return .warn }; return .good }
}

/// A short list of what she did, newest first. Each line says whether it worked in words and an icon.
struct HistoryList: View {
    let rows: [HistoryRow]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { i, row in
                HStack(spacing: 12) {
                    Image(systemName: icon(row)).foregroundStyle(color(row)).frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.title)
                        Text(row.at, format: .dateTime.weekday().hour().minute()).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(word(row)).font(.callout).foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
                if i < rows.count - 1 { Divider() }
            }
        }
    }
    private func icon(_ r: HistoryRow) -> String {
        switch r.result { case .worked: "checkmark.circle"; case .failed: "xmark.circle"; case .notSure: "questionmark.circle"; case .note: "circle.dotted" }
    }
    private func color(_ r: HistoryRow) -> Color {
        switch r.result { case .worked: Dash.accent; case .failed: .red; case .notSure: .orange; case .note: .secondary }
    }
    private func word(_ r: HistoryRow) -> String {
        switch r.result { case .worked: "Worked"; case .failed: "Didn't work"; case .notSure: "Not sure"; case .note: "" }
    }
}


extension HomePage {
    /// One line under a watch: how often, what kind, how she reports, and anything waiting on the owner.
    static func caption(_ w: Watch) -> String {
        if let s = w.signIn {
            switch s.step {
            case .paused: return "Paused: sign in on the page, then tell her \"done\""
            case .replied: return "Waiting for you to sign in"
            default: return "Needs you to sign in on the page she opened"
            }
        }
        if w.paused, w.why == "cut" { return "Paused: you stopped her mid-update. Say \"resume watching\" to bring it back" }
        if w.paused { return w.why == "missed" ? "Paused after 3 missed calls: tell her to resume" : "Paused: tell her to resume" }
        let often = WatchAsk.often(w.interval).capitalizedFirst
        let kind: String
        switch w.mode {
        case .once: kind = "Once, then done"
        case .every: kind = often
        case .when: kind = "\(often), when it happens"
        case .new: kind = "\(often), only new things"
        }
        let how = w.tell == [.call, .mac] ? "calls you and tells you on the Mac" : w.tell.contains(.call) ? "calls you" : "tells you on the Mac"
        var line = "\(kind) · \(how)"
        if w.fails >= 3 { line += " · having trouble checking, still trying" }
        if w.missed > 0 { line += " · \(w.missed) missed call\(w.missed == 1 ? "" : "s")" }
        if !w.followUp.isEmpty { line += " · then: \(w.followUp)" }
        return line
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
