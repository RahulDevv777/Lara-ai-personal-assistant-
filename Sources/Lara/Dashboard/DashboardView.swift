import LaraCore
import LaraMac
import SwiftUI

enum DashPage: String, CaseIterable, Identifiable {
    case home = "Home", activity = "Activity", brains = "Brains", voice = "Voice", tutor = "Tutor", connections = "Connections", you = "You", permissions = "Permissions", phone = "Phone"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: "house"
        case .activity: "clock.arrow.circlepath"
        case .brains: "brain"
        case .voice: "waveform"
        case .tutor: "graduationcap"
        case .connections: "link"
        case .you: "person"
        case .permissions: "lock.shield"
        case .phone: "phone"
        }
    }
}

/// Lara's own window: a sidebar and one page. Everything that was in Settings is here too.
struct DashboardView: View {
    @ObservedObject var model: AppModel
    @AppStorage("dashboard.page") private var saved = DashPage.home.rawValue
    private var page: DashPage { DashPage(rawValue: saved) ?? .home }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 860, minHeight: 560)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: "circle.hexagongrid").font(.title3).foregroundStyle(Dash.accent)
                Text("Lara").font(.title3.weight(.semibold))
            }
            .padding(.horizontal, 12).padding(.top, 36).padding(.bottom, 20)
            .accessibilityElement(children: .combine)
            ForEach(Array(DashPage.allCases.enumerated()), id: \.element.id) { i, p in
                Button { saved = p.rawValue } label: {
                    Label(p.rawValue, systemImage: p.icon)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(RoundedRectangle(cornerRadius: 8).fill(p == page ? Dash.accent.opacity(0.14) : .clear))
                        .foregroundStyle(p == page ? Dash.accent : Color.primary)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
                .accessibilityAddTraits(p == page ? .isSelected : [])
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(width: Dash.sidebarWidth)
        .background(Color(nsColor: .underPageBackgroundColor).opacity(0.5))
    }

    @ViewBuilder private var detail: some View {
        switch page {
        case .home: HomePage(model: model, lara: model.coordinator, confirmer: model.confirmer)
        case .activity: ActivityPage(model: model)
        case .brains: settings("Brains") { BrainsTab(model: model) }
        case .voice: settings("Voice") { VoiceTab(model: model) }
        case .tutor: settings("Tutor") { TutorTab(model: model) }
        case .connections: settings("Connections") { ConnectionsTab(model: model) }
        case .you: settings("You") { YouTab(model: model) }
        case .permissions: settings("Permissions") { PermissionsView() }
        case .phone: settings("Phone") { PhoneTabHost(model: model) }
        }
    }

    private func settings<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 28, weight: .semibold)).padding([.horizontal, .top], Dash.pad).padding(.bottom, 8)
            content()
        }
    }
}
