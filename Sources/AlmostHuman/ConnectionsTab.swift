import AlmostHumanCore
import AlmostHumanMac
import SwiftUI

extension AppModel {
    /// Tries the service first; only one that answers is saved as connected. Returns what went wrong, or nil.
    func connect(_ id: String, key: String) async -> String? {
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if let problem = await Connections.check(id, key: k.isEmpty ? nil : k, transport: connectionTransport) { return problem }
        do {
            if k.isEmpty { try keys.delete(for: Connections.keyName(id)) } else { try keys.save(k, for: Connections.keyName(id)) }
        } catch {
            return "I couldn't keep the key in the Keychain."
        }
        if !config.connections.contains(id) { config.connections.append(id) }
        save()
        return nil
    }

    /// A service the owner types in themselves. Tried first; saved only if it answers.
    func addCustom(name: String, address: String, key: String, signIn: Bool = false) async -> String? {
        let made: CustomConnection
        switch CustomConnection.make(name: name, address: address, existing: config.customConnections) {
        case .failure(let e): return e.message
        case .success(let c): made = c
        }
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if signIn {
            let (tokens, problem) = await browserSignIn(made.service)
            guard let tokens else { return problem }
            if let p = keepSignIn(made.id, tokens) { return p }
        } else {
            if let problem = await Connections.check(made.service, key: k.isEmpty ? nil : k, transport: connectionTransport) { return problem }
            do { if !k.isEmpty { try keys.save(k, for: Connections.keyName(made.id)) } } catch { return "I couldn't keep the key in the Keychain." }
        }
        config.customConnections.append(made)
        config.connections.append(made.id)
        save()
        return nil
    }

    /// Opens the service's own sign-in page in the browser, then tries what came back before keeping it.
    private func browserSignIn(_ service: ConnectionService, app: OAuthApp? = nil) async -> (OAuthTokens?, String?) {
        guard let url = service.url else { return (nil, "That service can't be connected yet.") }
        let tokens: OAuthTokens
        do {
            tokens = try await OAuth.signIn(server: url, app: app, transport: connectionTransport, receiver: LoopbackReceiver(),
                                            open: { NSWorkspace.shared.open($0) })
        } catch is CancellationError {
            return (nil, "Sign-in stopped.")
        } catch {
            return (nil, "Couldn't sign in to \(service.name): " + ((error as? MCPError)?.message(service.name) ?? "something went wrong."))
        }
        if let problem = await Connections.check(service, key: tokens.access, transport: connectionTransport) { return (nil, problem) }
        return (tokens, nil)
    }

    private func keepSignIn(_ id: String, _ t: OAuthTokens) -> String? {
        do {
            try keys.save(String(decoding: try JSONEncoder().encode(t), as: UTF8.self), for: Connections.signInName(id))
            try keys.delete(for: Connections.keyName(id))
        } catch { return "I couldn't keep the sign-in in the Keychain." }
        return nil
    }

    func signIn(_ id: String, app: OAuthApp? = nil) async -> String? {
        guard let service = ConnectionService.all.first(where: { $0.id == id }) else { return "That service can't be connected yet." }
        let (tokens, problem) = await browserSignIn(service, app: app)
        guard let tokens else { return problem }
        if let p = keepSignIn(id, tokens) { return p }
        if !config.connections.contains(id) { config.connections.append(id) }
        save()
        return nil
    }

    func disconnect(_ id: String) -> String? {
        config.connections.removeAll { $0 == id }
        config.customConnections.removeAll { $0.id == id }
        save()
        try? keys.delete(for: Connections.signInName(id))
        do { try keys.delete(for: Connections.keyName(id)) } catch { return "Disconnected, but the key couldn't be removed from the Keychain." }
        return nil
    }
}

struct ConnectionsTab: View {
    @ObservedObject var model: AppModel
    @State private var typed: [String: String] = [:]
    @State private var busy: String?
    @State private var notes: [String: String] = [:]
    @State private var newName = ""
    @State private var newAddress = ""
    @State private var newKey = ""
    @State private var newNote: String?
    @State private var work: Task<Void, Never>?

    var body: some View {
        Form {
            Section {
                Text("Almost Human uses a connection only when you say its name. Looking things up runs straight away; anything that could change something asks you first.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Ready") {
                ForEach(services(.ready), id: \.id) { ready($0) }
            }
            Section("Your own") {
                ForEach(model.config.customConnections, id: \.id) { ready($0.service) }
                TextField("Name you will say, e.g. Linear", text: $newName)
                TextField("Address (https://…)", text: $newAddress)
                SecureField("Key (if it needs one)", text: $newKey)
                Button(busy == "new" ? "Connecting…" : "Add and connect") {
                    busy = "new"; newNote = nil
                    Task {
                        newNote = await model.addCustom(name: newName, address: newAddress, key: newKey)
                        if newNote == nil { newName = ""; newAddress = ""; newKey = "" }
                        busy = nil
                    }
                }
                .disabled(busy != nil || newName.isEmpty || newAddress.isEmpty)
                Button("Sign in with browser instead") {
                    busy = "new"; newNote = nil
                    work = Task {
                        newNote = await model.addCustom(name: newName, address: newAddress, key: "", signIn: true)
                        if newNote == nil { newName = ""; newAddress = ""; newKey = "" }
                        busy = nil; work = nil
                    }
                }
                .disabled(busy != nil || newName.isEmpty || newAddress.isEmpty)
                if busy == "new", work != nil { Button("Stop") { work?.cancel() } }
                if let n = newNote { Text(n).font(.caption).foregroundStyle(.red) }
                Text("Any service that offers an MCP address works here. Get the address and key from that service's own page, and make the key read-only if it lets you. Almost Human uses it only when you say its name.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Not added yet") {
                Text("Zapier: copy its MCP address from Zapier and add it under Your own. Home Assistant: add its address (http://…local:8123/…) under Your own, with a long-lived token as the key. Not tried yet.")
                    .foregroundStyle(.secondary)
            }
            Section("Can't be added") {
                ForEach(ConnectionService.all, id: \.id) { s in
                    if case .cannot(let why) = s.standing {
                        LabeledContent(s.name) { Text(why).foregroundStyle(.secondary) }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func services(_ standing: ConnectionService.Standing) -> [ConnectionService] {
        ConnectionService.all.filter { $0.standing == standing }
    }

    @ViewBuilder private func ready(_ s: ConnectionService) -> some View {
        let on = model.config.connections.contains(s.id)
        HStack {
            Text(s.name).frame(width: 120, alignment: .leading)
            if on {
                Text("Connected" + (model.keys.key(for: Connections.signInName(s.id)) != nil ? ", signed in"
                    : model.keys.key(for: Connections.keyName(s.id)).map { ", key " + KeychainKeyStore.lastFour($0) } ?? ", no key"))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Disconnect") { notes[s.id] = model.disconnect(s.id) }
            } else if s.signIn {
                if s.ownApp != nil {
                    TextField("Client ID", text: Binding(get: { typed[s.id + ".app"] ?? "" }, set: { typed[s.id + ".app"] = $0 }))
                    SecureField("Secret", text: Binding(get: { typed[s.id + ".secret"] ?? "" }, set: { typed[s.id + ".secret"] = $0 }))
                } else { Spacer() }
                if busy == s.id {
                    Button("Stop") { work?.cancel() }
                } else {
                    Button("Sign in with browser") {
                        busy = s.id; notes[s.id] = nil
                        let app = s.ownApp == nil ? nil : OAuthApp(id: (typed[s.id + ".app"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
                                                                   secret: (typed[s.id + ".secret"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines))
                        work = Task {
                            notes[s.id] = await model.signIn(s.id, app: app)
                            if notes[s.id] == nil { typed[s.id + ".app"] = nil; typed[s.id + ".secret"] = nil }
                            busy = nil; work = nil
                        }
                    }
                    .disabled(busy != nil || (s.ownApp != nil && (typed[s.id + ".app"] ?? "").trimmingCharacters(in: .whitespaces).isEmpty))
                }
            } else {
                SecureField(s.needsKey ? "Key" : "Key (optional)", text: Binding(get: { typed[s.id] ?? "" }, set: { typed[s.id] = $0 }))
                Button(busy == s.id ? "Connecting…" : "Connect") {
                    busy = s.id; notes[s.id] = nil
                    Task {
                        notes[s.id] = await model.connect(s.id, key: typed[s.id] ?? "")
                        if notes[s.id] == nil { typed[s.id] = nil }
                        busy = nil
                    }
                }
                .disabled(busy != nil)
            }
        }
        if !on, let own = s.ownApp {
            Text(own + "\n" + OAuthApp.returnAddress).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
        }
        if !on {
            Text(s.signIn ? "Opens \(s.name)'s own page in your browser. Sign in there and come back. Where \(s.name) allows it, Almost Human asks only to look, not change."
                 : s.keyHelp ?? "A key is optional. If you add one, make it read-only on the service's own website.")
                .font(.caption).foregroundStyle(.secondary)
        }
        if let note = notes[s.id] { Text(note).font(.caption).foregroundStyle(.red) }
    }
}
