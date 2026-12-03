import AppKit
import Combine
import LaraCore
import LaraMac

/// Asks the owner yes/no on the overlay card.
@MainActor
final class OverlayConfirmer: ObservableObject, Confirmer {
    @Published var question: String?
    weak var voice: TurnCoordinator?
    private var asked = 0
    private var listening: Task<Void, Never>?
    private var waiting: CheckedContinuation<Bool, Never>?

    nonisolated func confirm(_ question: String) async -> Bool {
        await MainActor.run { NSSound.beep() }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { c in
                Task { @MainActor in
                    self.waiting?.resume(returning: false)
                    self.waiting = c
                    self.question = question
                    self.asked += 1
                    let id = self.asked
                    // The owner can also just say yes or no.
                    if let voice = self.voice {
                        self.listening = Task { @MainActor in
                            // A scheduled message is asked twice at most and never left hanging (BUG-35).
                            let yes = ScheduledSend.isQuestion(question)
                                ? await ScheduledSend.answer(question) { await voice.ask($0) }
                                : await voice.ask(question)
                            if let yes, !Task.isCancelled, self.asked == id, self.question != nil { self.answer(yes) }
                        }
                    }
                }
            }
        } onCancel: {
            Task { @MainActor in self.answer(false) }
        }
    }

    func answer(_ yes: Bool) {
        listening?.cancel(); listening = nil
        waiting?.resume(returning: yes); waiting = nil
        question = nil
    }
}

/// Builds Lara from her settings and keeps the pieces in step when settings change.
@MainActor
final class AppModel: ObservableObject {
    @Published var config: LaraConfig
    @Published var status: String?
    @Published var probing: String?

    let keys = CachedKeys(KeychainKeyStore())
    let confirmer = OverlayConfirmer()
    let coordinator: TurnCoordinator
    let screen = MacScreen()
    private let transport = URLSessionTransport()
    private let router: Router
    private let brain: AgentBrain
    private let synth: SwitchableSynth
    private let speech: SpeechQueue
    private let transcriber = WhisperTranscriber()
    private let log: ActivityLog?
    /// What the owner told Lara to remember. If the file can't open, she works without it.
    private let memory: MemoryStore?
    private var hotkey: HotkeyMonitor?
    private var wake: AppleWakeWord?
    private var askingSpeech = false
    private var voiceReady = false
    /// She is saying something nobody asked for just now (the evening reminder, a job's result).
    private var unprompted = false
    /// What a finished job found, waiting for a quiet moment.
    private var sender: ToolSpec?
    private var warned: [Int64: Date] = [:]
    private var jobNews: [String] = []
    private var runJob: (@Sendable (String) async -> JobRunner.Report)?
    private var watch: AnyCancellable?
    let configURL = LaraConfig.defaultURL

    static var ownerName: String { NSFullUserName().split(separator: " ").first.map(String.init) ?? "" }

    init() {
        let config = (try? LaraConfig.load(from: LaraConfig.defaultURL)) ?? .defaults
        self.config = config
        router = Router(config: config.routing)
        log = try? ActivityLog(url: LaraConfig.defaultURL.deletingLastPathComponent().appendingPathComponent("activity.sqlite"))
        memory = try? MemoryStore(url: LaraConfig.defaultURL.deletingLastPathComponent().appendingPathComponent("memory.sqlite"))
        synth = SwitchableSynth(KokoroSynthesizer(voice: config.voice.voice, speed: Float(config.voice.speed)))
        speech = SpeechQueue(synth: synth, out: AudioPlayer())
        brain = AgentBrain(loop: AgentLoop(router: router, client: { _ in nil }, registry: ToolRegistry([]),
                                           gate: { SafetyGate(settings: SafetySettings()) }, confirmer: confirmer),
                           system: "", actionsEnabled: config.safety.actionsEnabled, screen: screen, memory: memory,
                           notebook: Notebook(home: NSHomeDirectory()))
        coordinator = TurnCoordinator(mic: MicCapture(), transcriber: transcriber, speech: speech, brain: brain)
        confirmer.voice = coordinator
        voiceInUse = (config.voice.voice, config.voice.speed)
        rebuildBrain()
        hotkey = HotkeyMonitor { [weak self] in self?.wakeUp { $0.toggle() } }
        hotkey?.start()
        watch = coordinator.$state.sink { [weak self] state in self?.stateChanged(state) }
        stateChanged(.hidden)
        Task { await prepareModels() }
        Task { [weak self] in
            var tick = 0
            while !Task.isCancelled {
                // A waiting message is looked at every 5 s, to catch a pause; everything else every 20 s.
                try? await Task.sleep(for: .seconds(5))
                tick += 1
                await self?.messageMoment()
                if tick % 4 == 0 { await self?.quietMoment() }
            }
        }
    }

    /// Things nobody just asked for: a finished job, the evening reminder, a job now due. One at a time.
    private func messageMoment() async {
        if coordinator.state == .hidden { await sendDueMessage() }
    }

    private func quietMoment() async {
        guard voiceReady else { return }
        if let news = jobNews.first {
            if await sayUnprompted(news) { jobNews.removeFirst() }
            return
        }
        let notebook = Notebook(home: NSHomeDirectory())
        if let message = notebook.eveningMessage() {
            try? await log?.record(ActivityEvent(at: Date(), turn: 0, kind: .notice, data: .object(["note": .string("evening reminder")])))
            if await sayUnprompted(message) { notebook.eveningSaid() }
            return
        }
        await runDueJob()
    }

    /// Sends a message the owner approved earlier, if one is due. The log gets its number only.
    private func sendDueMessage() async {
        guard let memory, let sender, let waiting = try? await memory.dueOutgoing(now: Date()),
              let next = waiting.first(where: { ScheduledSend.ready($0.message, late: $0.late, screen: ScheduledSend.screenBusy) }) else { return }
        // WhatsApp is driven on screen: say so first, and go on only if the hands are still off a moment later.
        if next.message.channel == "whatsapp", !next.late, voiceReady {
            guard let line = ScheduledSend.warning(lastSaid: warned[next.message.id], now: Date()), await sayUnprompted(line) else { return }
            warned[next.message.id] = Date()
            try? await Task.sleep(for: .seconds(2))
            guard coordinator.state == .hidden, ScheduledSend.screenBusy() == nil else { return }
        }
        guard let due = try? await memory.takeDueOutgoing(id: next.message.id, now: Date(), calendar: .current) else { return }
        warned[next.message.id] = nil
        await messageNote("due", due.message.id)
        let done = await ScheduledSend.deliver(due.message, late: due.late, send: sender, screen: ScheduledSend.screenBusy)
        await messageNote(done.sent ? "sent" : "not sent", due.message.id)
        jobNews.append("From your schedule. " + done.say)
    }

    private func messageNote(_ what: String, _ id: Int64) async {
        try? await log?.record(ActivityEvent(at: Date(), turn: 0, kind: .notice, data: .object(["note": .string("scheduled message \(what)"), "number": .number(Double(id))])))
    }

    /// Runs a due job out of the conversation. While the model is resting the job simply stays due.
    private func runDueJob() async {
        guard let memory, let runJob else { return }
        if let main = await router.candidates(for: .main).first, await router.isResting(main) { return }
        guard let job = try? await memory.takeDue(now: Date(), calendar: .current) else { return }
        await jobNote("started", job.id)
        let report = await runJob(job.what)
        await jobNote(report.blocked ? "blocked" : report.completed ? "ran" : "failed", job.id)
        let text = report.completed && !report.spoken.isEmpty ? report.spoken : "I couldn't finish your scheduled job. \(report.spoken)"
        await memory.keepResult(what: job.what, result: text)
        jobNews.append("From your schedule. " + text)
    }

    /// The log gets the job's number and what happened, never its words.
    private func jobNote(_ what: String, _ id: Int64) async {
        try? await log?.record(ActivityEvent(at: Date(), turn: 0, kind: .notice, data: .object(["note": .string("job \(what)"), "job": .number(Double(id))])))
    }

    /// Says it only while she is hidden and quiet, so it never cuts into a conversation.
    private func sayUnprompted(_ message: String) async -> Bool {
        guard coordinator.state == .hidden, !(await speech.isSpeaking), coordinator.state == .hidden, !unprompted else { return false }
        unprompted = true
        await speech.say(message)
        await speech.finish()
        unprompted = false
        return true
    }

    /// Opens Lara. If she is saying something unprompted, she stops first: the mic must never hear her read a note
    /// or a web result and take it for a request.
    func wakeUp(_ open: @escaping @MainActor (TurnCoordinator) -> Void) {
        guard unprompted else { return open(coordinator) }
        unprompted = false
        Task {
            await speech.stop()
            open(coordinator)
        }
    }

    // MARK: settings

    private var voiceInUse: (String, Double)?

    func save() {
        try? config.save(to: configURL)
        Task { await router.update(config.routing) }
        rebuildBrain()
        let v = (config.voice.voice, config.voice.speed)
        if let old = voiceInUse, old != v {
            synth.set(KokoroSynthesizer(voice: v.0, speed: Float(v.1)))
        }
        voiceInUse = v
        stateChanged(coordinator.state)
    }

    private func rebuildBrain() {
        let cfg = config, keys = self.keys, transport = self.transport, safety = cfg.safety
        let base = MacTools.all(screen: screen) + (memory.map { [MemoryTools.make($0), ShortcutTools.make($0), ScheduleTools.make($0), MacTools.scheduledMessages($0)] } ?? [])
        let tools = memory.map { OutgoingGuard.wrap(base, store: $0) } ?? base
        sender = base.first { $0.name == "send_message" }
        let loop = AgentLoop(router: router, client: { Clients.make($0, config: cfg, keys: keys, transport: transport) },
                             registry: ToolRegistry(tools), gate: { SafetyGate(settings: safety) }, confirmer: confirmer, log: log)
        let system = Persona.systemPrompt(cfg.persona, ownerName: Self.ownerName,
                                          platform: MacTools.platform,
                                          voice: true)
        brain.update(loop: loop, system: system, actionsEnabled: safety.actionsEnabled)
        let router = self.router, log = self.log, memory = self.memory
        runJob = { what in
            // What she remembers (their town, say) goes with a job as it does with any request.
            let facts = await memory?.stateLines() ?? []
            return await JobRunner.run(what, router: router, client: { Clients.make($0, config: cfg, keys: keys, transport: transport) },
                                tools: tools, settings: safety, system: system, facts: facts, log: log)
        }
        brain.setLearner(memory.map { Learner(store: $0, router: router,
                                              client: { Clients.make($0, config: cfg, keys: keys, transport: transport) }, log: log) })
    }

    func saveKey(_ key: String, for provider: String) {
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !k.isEmpty else { return }
        try? keys.save(k, for: provider)
        objectWillChange.send()
    }

    func removeKey(for provider: String) {
        try? keys.delete(for: provider)
        objectWillChange.send()
    }

    func models(for provider: String) async -> [String] {
        guard let p = config.provider(provider) else { return [] }
        return (try? await ModelCatalog.list(p, key: keys.key(for: provider), transport: transport)) ?? []
    }

    func probe(_ ref: ModelRef) async {
        probing = "Checking \(ref.model)…"
        guard let c = Clients.make(ref, config: config, keys: keys, transport: transport) else {
            probing = "Add a key for \(ref.provider) first."
            return
        }
        let r = await ModelProbe.run(c, model: ref.model)
        config.probes[ref.description] = r
        save()
        probing = nil
    }

    func speakSample() {
        Task {
            await speech.say("Hi, I'm \(config.persona.name). This is how I sound.")
        }
    }

    // MARK: life

    private func prepareModels() async {
        status = "Getting my ears ready (first time takes a few minutes)…"
        do { try await transcriber.prepare() } catch { status = error.localizedDescription; return }
        status = "Getting my voice ready…"
        do { try await synth.prepare() } catch { status = "My voice didn't load: \(error.localizedDescription)"; return }
        status = nil
        voiceReady = true
    }

    /// The wake word listens only while Lara is hidden, so it never fights her ears for the mic.
    private func stateChanged(_ state: LaraState) {
        let want = (state == .hidden || state == .idle) && config.voice.wakeWord
        if want, wake == nil, !askingSpeech {
            askingSpeech = true
            Task { [weak self] in
                guard let self else { return }
                let allowed = await AppleWakeWord.requestPermission()
                askingSpeech = false
                guard coordinator.state == .hidden || coordinator.state == .idle, config.voice.wakeWord, wake == nil else { return }
                guard allowed else { status = "\"Hey \(config.persona.name)\" needs Speech Recognition permission (Settings, Permissions)."; return }
                let w = AppleWakeWord(name: config.persona.name)
                do {
                    try w.start { [weak self] in self?.wakeUp { $0.summon() } }
                    wake = w
                } catch {
                    status = error.localizedDescription
                }
            }
        } else if !want, let w = wake {
            w.stop(); wake = nil
        }
    }
}
