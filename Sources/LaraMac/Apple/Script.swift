import Foundation
import LaraCore

/// Runs AppleScript through `osascript`. The owner's words always travel as arguments (`on run argv`),
/// never inside the script's text, so nothing they say (or a page says) can become code.
public enum Script {
    public typealias Runner = @Sendable (_ source: String, _ args: [String]) async throws -> String

    public static let live: Runner = { source, args in try await run(source, args: args) }

    public static func run(_ source: String, args: [String], timeout: Duration = .seconds(30)) async throws -> String {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-"] + args
        let input = Pipe(), output = Pipe(), errors = Pipe()
        p.standardInput = input; p.standardOutput = output; p.standardError = errors
        let done = ShellTools.Flag()
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
            p.terminationHandler = { _ in if done.set() { c.resume() } }
            do { try p.run() } catch { if done.set() { c.resume(throwing: error) }; return }
            input.fileHandleForWriting.write(Data(source.utf8))
            try? input.fileHandleForWriting.close()
            Task { try? await Task.sleep(for: timeout); if p.isRunning { p.terminate() } }
        }
        let out = String(decoding: (try? output.fileHandleForReading.readToEnd()) ?? Data(), as: UTF8.self)
        let err = String(decoding: (try? errors.fileHandleForReading.readToEnd()) ?? Data(), as: UTF8.self)
        guard p.terminationStatus == 0 else { throw HandsError(friendly(err)) }
        return out.trimmingCharacters(in: .newlines)
    }

    /// osascript's error in words the owner can act on.
    static func friendly(_ err: String) -> String {
        if err.contains("-1743") || err.localizedCaseInsensitiveContains("not authorized") {
            return "Lara isn't allowed to control that app yet. Allow it in System Settings → Privacy & Security → Automation → Lara."
        }
        if err.contains("-600") { return "That app isn't running and couldn't be started." }
        let line = err.split(separator: "\n").first.map(String.init) ?? "The app didn't do it."
        return line.replacingOccurrences(of: #"^\d+:\d+: execution error: "#, with: "", options: .regularExpression)
    }
}
