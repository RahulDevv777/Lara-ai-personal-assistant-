import LaraCore
import SwiftUI

struct ActivityPage: View {
    @ObservedObject var model: AppModel
    @State private var rows: [HistoryRow] = []
    @State private var loaded = false
    @State private var showFailedOnly = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Activity").font(.system(size: 28, weight: .semibold))
                        Text("What she did and whether it worked. Only the action's name and result, never what you said.")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Only what didn't work", isOn: $showFailedOnly).toggleStyle(.checkbox)
                }
                if !loaded {
                    ProgressView().controlSize(.small)
                } else if shown.isEmpty {
                    Text(showFailedOnly ? "Nothing failed. Good." : "Nothing yet.").foregroundStyle(.secondary)
                } else {
                    ForEach(days, id: \.day) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.day, format: .dateTime.weekday(.wide).day().month(.wide)).font(.headline)
                            Tile { HistoryList(rows: group.rows) }
                        }
                    }
                }
            }
            .padding(Dash.pad)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .task {
            while !Task.isCancelled {
                if let log = model.activity { rows = (try? await log.history(limit: 300)) ?? rows }
                loaded = true
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    private var shown: [HistoryRow] { showFailedOnly ? rows.filter { $0.result == .failed } : rows }
    private var days: [(day: Date, rows: [HistoryRow])] {
        let cal = Calendar.current
        var order: [Date] = [], by: [Date: [HistoryRow]] = [:]
        for r in shown {
            let d = cal.startOfDay(for: r.at)
            if by[d] == nil { order.append(d) }
            by[d, default: []].append(r)
        }
        return order.map { ($0, by[$0] ?? []) }
    }
}
