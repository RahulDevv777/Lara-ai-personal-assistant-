import AVFoundation
import Contacts
import EventKit
import Combine
import ApplicationServices
import CoreGraphics
import LaraCore
import LaraMac
import Speech
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        TabView {
            BrainsTab(model: model).tabItem { Label("Brains", systemImage: "brain") }
            VoiceTab(model: model).tabItem { Label("Voice", systemImage: "waveform") }
            YouTab(model: model).tabItem { Label("You", systemImage: "person") }
            PermissionsView().tabItem { Label("Permissions", systemImage: "lock.shield") }
        }
        .padding(20)
        .frame(width: 560, height: 470)
    }
}

private struct BrainsTab: View {
    @ObservedObject var model: AppModel
    @State private var nvidiaKey = ""
    @State private var geminiKey = ""
    @State private var catalog: [String: [String]] = [:]

    var body: some View {
        Form {
            Section("Keys (kept in your Mac's Keychain)") {
                keyRow("NVIDIA", id: "nvidia", text: $nvidiaKey, link: "https://build.nvidia.com")
                keyRow("Google AI Studio", id: "gemini", text: $geminiKey, link: "https://aistudio.google.com/apikey")
            }
            Section("Which brain Lara uses") {
                modelPicker("Main brain", ref: Binding(get: { model.config.routing.main }, set: { model.config.routing.main = $0; model.save() }))
                modelPicker("Backup", ref: Binding(get: { model.config.routing.fallbacks.first }, set: {
                    model.config.routing.fallbacks = $0.map { [$0] } ?? []; model.save()
                }))
                if let p = model.probing { Text(p).font(.caption) }
                ForEach(problems, id: \.self) { Text($0).foregroundStyle(.red).font(.caption) }
            }
        }
        .formStyle(.grouped)
        .task { for p in ["nvidia", "gemini"] where model.keys.key(for: p) != nil { catalog[p] = await model.models(for: p) } }
    }

    private var problems: [String] {
        var probes: [ModelRef: ProbeResult] = [:]
        for (k, v) in model.config.probes { if let r = ModelRef(k) { probes[r] = v } }
        return model.config.routing.problems(probes: probes)
    }

    private func keyRow(_ label: String, id: String, text: Binding<String>, link: String) -> some View {
        HStack {
            Text(label).frame(width: 120, alignment: .leading)
            if let k = model.keys.key(for: id) {
                Text(KeychainKeyStore.lastFour(k)).foregroundStyle(.secondary)
                Spacer()
                Button("Remove") { model.removeKey(for: id); catalog[id] = nil }
            } else {
                SecureField("Paste key", text: text)
                Button("Save") {
                    model.saveKey(text.wrappedValue, for: id); text.wrappedValue = ""
                    Task { catalog[id] = await model.models(for: id) }
                }
                Link("Get one", destination: URL(string: link)!)
            }
        }
    }

    private func modelPicker(_ label: String, ref: Binding<ModelRef?>) -> some View {
        let options = ["nvidia", "gemini"].flatMap { p in (catalog[p] ?? []).map { ModelRef("\(p):\($0)")! } }
        let all = Array(Set(options + [ref.wrappedValue].compactMap { $0 })).sorted { $0.description < $1.description }
        return HStack {
            Picker(label, selection: ref) {
                Text("None").tag(ModelRef?.none)
                ForEach(all, id: \.self) { r in Text(probeMark(r) + r.description).tag(Optional(r)) }
            }
            if let r = ref.wrappedValue { Button("Check") { Task { await model.probe(r) } } }
        }
    }

    private func probeMark(_ r: ModelRef) -> String {
        guard let p = model.config.probes[r.description] else { return "" }
        return p.toolCalls && p.images ? "✓ " : p.toolCalls ? "◐ " : "✗ "
    }
}

private struct VoiceTab: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Form {
            Picker("Voice", selection: Binding(get: { model.config.voice.voice }, set: { model.config.voice.voice = $0; model.save() })) {
                ForEach(KokoroSynthesizer.voices, id: \.self) { Text($0).tag($0) }
            }
            HStack {
                Text("Speed")
                Slider(value: Binding(get: { model.config.voice.speed }, set: { model.config.voice.speed = $0 }), in: 0.8...1.2) { editing in
                    if !editing { model.save() }
                }
                Text(String(format: "%.2f×", model.config.voice.speed)).monospacedDigit()
            }
            Button("Hear it") { model.speakSample() }
            Toggle("Wake up when I say \"Hey \(model.config.persona.name)\"", isOn: Binding(get: { model.config.voice.wakeWord }, set: { model.config.voice.wakeWord = $0; model.save() }))
            Toggle("Let me interrupt her by talking", isOn: Binding(get: { model.config.voice.interrupt }, set: { model.config.voice.interrupt = $0; model.save() }))
            Text("While she speaks an answer the mic stays on, with her own voice taken out of it.")
                .font(.caption).foregroundStyle(.secondary)
            Text("Lara's voice runs on this Mac (Kokoro). Hearing \"Hey \(model.config.persona.name)\" uses your Mac's on-device speech recognition; nothing is sent anywhere.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }
}

private struct YouTab: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Form {
            TextField("What should \(model.config.persona.name) call you?", text: Binding(get: { model.config.persona.addressAs }, set: { model.config.persona.addressAs = $0 }))
                .onSubmit { model.save() }
            Picker("Humour", selection: Binding(get: { model.config.persona.humor }, set: { model.config.persona.humor = $0; model.save() })) {
                Text("Playful").tag(Humor.playful); Text("A little").tag(Humor.light); Text("None").tag(Humor.off)
            }
            Toggle("Let \(model.config.persona.name) act (open apps, click, type) without asking", isOn: Binding(get: { model.config.safety.actionsEnabled }, set: { model.config.safety.actionsEnabled = $0; model.save() }))
            Text("Sending, paying, deleting and overwriting always ask first.").font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }
}

struct PermissionsView: View {
    @State private var tick = 0
    private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            row("Microphone", "So Lara can hear you.", ok: AVCaptureDevice.authorizationStatus(for: .audio) == .authorized, pane: "Privacy_Microphone") {
                AVCaptureDevice.requestAccess(for: .audio) { _ in }
            }
            row("Speech Recognition", "Only for hearing \"Hey Lara\".", ok: SFSpeechRecognizer.authorizationStatus() == .authorized, pane: "Privacy_SpeechRecognition") {
                SFSpeechRecognizer.requestAuthorization { _ in }
            }
            row("Screen Recording", "So Lara can see your screen when you ask.", ok: CGPreflightScreenCaptureAccess(), pane: "Privacy_ScreenCapture") {
                _ = CGRequestScreenCaptureAccess()
            }
            row("Accessibility", "So Right Shift works in every app.", ok: AXIsProcessTrusted(), pane: "Privacy_Accessibility") {
                _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
            }
            row("Calendars", "So Lara can read and add events.", ok: EKEventStore.authorizationStatus(for: .event) == .fullAccess, pane: "Privacy_Calendars") {
                Task { _ = try? await EKEventStore().requestFullAccessToEvents() }
            }
            row("Reminders", "So Lara can read and add reminders.", ok: EKEventStore.authorizationStatus(for: .reminder) == .fullAccess, pane: "Privacy_Reminders") {
                Task { _ = try? await EKEventStore().requestFullAccessToReminders() }
            }
            row("Contacts", "So Lara can find who to message.", ok: CNContactStore.authorizationStatus(for: .contacts) == .authorized, pane: "Privacy_Contacts") {
                CNContactStore().requestAccess(for: .contacts) { _, _ in }
            }
            Text("Notes, Mail and Messages ask the first time Lara uses them (Automation).").font(.caption).foregroundStyle(.secondary)
            Text("After turning on Screen Recording or Accessibility, quit and reopen Lara.").font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .id(tick)
        .onReceive(timer) { _ in tick += 1 }
    }

    private func row(_ name: String, _ why: String, ok: Bool, pane: String, ask: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.circle").foregroundStyle(ok ? .green : .orange)
            VStack(alignment: .leading) { Text(name); Text(why).font(.caption).foregroundStyle(.secondary) }
            Spacer()
            if !ok {
                Button("Allow") { ask() }
                Button("Open Settings") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
                }
            }
        }
    }
}
