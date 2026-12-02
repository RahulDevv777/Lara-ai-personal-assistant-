import Foundation

/// `run_command`: a shell command in zsh, checked by `CommandRules` before it runs.
public enum ShellTools {
    static let maxOutput = 8_000

    public static func make(home: String) -> [ToolSpec] {
        let run = ToolSpec(
            declaration: ToolDeclaration(
                name: "run_command",
                description: "Run a shell command (zsh) on this Mac and get its output. Commands that delete, move, kill, change settings, push or run downloaded code ask the owner first; administrator (sudo) and password commands are refused. Prefer the file tools for reading and writing files.",
                parameters: .object(["command": .string("The command line"), "folder": .string("Folder to run it in (default ~)")], required: ["command"])),
            timeout: .seconds(70),
            classify: { a in
                let folder = a["folder"]?.stringValue ?? "~"
                if case .block(let r) = PathRules.check(folder, mode: .read, home: home).verdict { return .blocked(r) }
                return CommandRules.classify(a["command"]?.stringValue ?? "", home: home)
            },
            run: { a, _ in
                let folder = PathRules.normalize(a["folder"]?.stringValue ?? "~", home: home)
                return await execute(a["command"]?.stringValue ?? "", folder: folder, timeout: .seconds(60))
            })
        return [run]
    }

    /// Runs `command` with keys and tokens removed from the environment. Output (stdout and stderr together)
    /// is capped; a command still running at `timeout` is stopped.
    public static func execute(_ command: String, folder: String, timeout: Duration) async -> ToolResult {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = ["-c", command]
        p.currentDirectoryURL = URL(fileURLWithPath: folder)
        p.environment = cleanEnvironment(ProcessInfo.processInfo.environment)
        p.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        p.standardOutput = pipe; p.standardError = pipe
        let out = Output()
        pipe.fileHandleForReading.readabilityHandler = { h in out.add(h.availableData) }

        let done = Flag()
        do {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                p.terminationHandler = { _ in if done.set() { c.resume() } }
                do { try p.run() } catch { if done.set() { c.resume(throwing: error) } ; return }
                Task {
                    try? await Task.sleep(for: timeout)
                    if p.isRunning { out.timedOut = true; p.terminate(); try? await Task.sleep(for: .seconds(1)); if p.isRunning { kill(p.processIdentifier, SIGKILL) } }
                }
            }
        } catch { return .failed("I couldn't start the command: \(error.localizedDescription)") }
        pipe.fileHandleForReading.readabilityHandler = nil
        out.add((try? pipe.fileHandleForReading.readToEnd()) ?? Data())

        let text = out.text.isEmpty ? "(no output)" : out.text
        if out.timedOut { return .failed("It ran too long (over \(Int(timeout.components.seconds)) s), so I stopped it.\n\(text)") }
        let code = p.terminationStatus
        return code == 0 ? .ok(text) : .failed("Exit code \(code).\n\(text)")
    }

    static func cleanEnvironment(_ env: [String: String]) -> [String: String] {
        env.filter { k, _ in
            let u = k.uppercased()
            return !(u.hasPrefix("LARA_") || u.hasPrefix("DAYMARK_") || u.contains("KEY") || u.contains("TOKEN") || u.contains("SECRET") || u.contains("PASSWORD"))
        }
    }

    final class Output: @unchecked Sendable {
        private let lock = NSLock()
        private var data = Data()
        private var cut = false
        private var stopped = false
        var timedOut: Bool { get { lock.withLock { stopped } } set { lock.withLock { stopped = newValue } } }
        func add(_ d: Data) {
            lock.withLock {
                guard !d.isEmpty, !cut else { return }
                data.append(d)
                if data.count > ShellTools.maxOutput * 4 { cut = true }
            }
        }
        var text: String {
            lock.withLock {
                var s = String(decoding: data, as: UTF8.self)
                if s.count > ShellTools.maxOutput || cut { s = String(s.prefix(ShellTools.maxOutput)) + "\n…(output cut)" }
                return s.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
    }

    public final class Flag: @unchecked Sendable {
        private let lock = NSLock()
        private var on = false
        public init() {}
        /// True the first time only.
        public func set() -> Bool { lock.withLock { if on { return false }; on = true; return true } }
    }
}
