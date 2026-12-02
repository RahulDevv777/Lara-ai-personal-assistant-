import Foundation

/// Decides, in code, what a shell command needs: run, ask the owner first, or refuse. The command is
/// split into its pieces (`;`, `&&`, `||`, `|`, `$(…)`, backticks, new lines) and every piece is checked.
public enum CommandRules {
    static let elevate: Set<String> = ["sudo", "su", "doas"]
    static let risky: Set<String> = ["rm", "rmdir", "srm", "shred", "unlink", "mv", "dd", "diskutil", "kill", "killall", "pkill",
                                     "launchctl", "chmod", "chown", "chflags", "shutdown", "reboot", "halt", "osascript", "truncate",
                                     "crontab", "tmutil", "csrutil", "spctl", "pmset", "networksetup", "scutil", "systemsetup"]
    static let wrappers: Set<String> = ["env", "nohup", "time", "command", "exec", "nice", "caffeinate", "xargs"]
    static let shells: Set<String> = ["sh", "bash", "zsh", "fish", "python", "python3", "perl", "ruby", "node"]

    public static func classify(_ command: String, home: String) -> RiskClass {
        let pieces = split(command)
        var why: String?
        for (i, words) in pieces.enumerated() {
            let expanded = words.map { expand($0, home: home) }
            // Secrets anywhere on the line: refuse.
            for w in expanded where looksLikePath(w) {
                if case .block(let r) = PathRules.check(w, mode: .read, home: home).verdict { return .blocked(r) }
            }
            guard let name = commandName(expanded) else { continue }
            if elevate.contains(name) { return .blocked("I don't run commands as administrator. Run that one yourself.") }
            if name == "security", expanded.contains(where: { $0.hasPrefix("find-") && $0.hasSuffix("-password") || $0 == "dump-keychain" }) {
                return .blocked("That reads saved passwords, so I don't run it.")
            }
            if why == nil { why = riskyReason(name, expanded, previous: i > 0 ? commandName(pieces[i - 1]) : nil, pipedFrom: pipedInto(command, piece: i)) }
        }
        if why == nil, overwritesWithRedirect(command) { why = "it replaces a file's contents" }
        if why != nil { return .outward(.riskyCommand, summary: "Run `\(command)`?") }
        return .act
    }

    static func riskyReason(_ name: String, _ w: [String], previous: String?, pipedFrom: Bool) -> String? {
        if risky.contains(name) { return name }
        let args = Array(w.drop { $0 != name }.dropFirst())
        switch name {
        case "defaults": if args.first.map({ ["write", "delete", "import"].contains($0) }) == true { return "defaults" }
        case "git":
            if args.first == "push" || args.first == "clean" || (args.first == "reset" && args.contains("--hard"))
                || (args.first == "checkout" && args.contains("--")) || (args.first == "branch" && args.contains("-D")) { return "git" }
        case "brew", "npm", "pip", "pip3": if args.first.map({ ["uninstall", "remove", "rm"].contains($0) }) == true { return "uninstall" }
        case "find": if args.contains("-delete") || args.contains("-exec") || args.contains("-execdir") { return "find" }
        default: break
        }
        if shells.contains(name), pipedFrom { return "runs downloaded code" }
        return nil
    }

    /// The command a piece runs, skipping `VAR=x` settings and wrappers like `env` or `xargs`.
    static func commandName(_ words: [String]) -> String? {
        for w in words {
            if w.contains("="), !w.hasPrefix("-"), !w.hasPrefix("/") { continue }
            if w.hasPrefix("-") { continue }
            let base = (w as NSString).lastPathComponent
            if wrappers.contains(base) { continue }
            return base
        }
        return nil
    }

    /// Whether piece `i` receives output through a `|`.
    static func pipedInto(_ command: String, piece i: Int) -> Bool {
        guard i > 0 else { return false }
        return separators(command).dropFirst(i - 1).first == "|"
    }

    /// `>` that isn't `>>`, `2>&1`, or into /dev/null.
    static func overwritesWithRedirect(_ command: String) -> Bool {
        let s = unquoted(command)
        guard let re = try? NSRegularExpression(pattern: #"(?<![>&0-9])[0-9]?>(?![>&])\s*([^\s;|&]+)"#) else { return false }
        for m in re.matches(in: s, range: NSRange(s.startIndex..., in: s)) {
            guard let r = Range(m.range(at: 1), in: s) else { continue }
            if s[r] != "/dev/null" { return true }
        }
        return false
    }

    // MARK: splitting

    /// Words of each piece of the command, quotes removed.
    static func split(_ command: String) -> [[String]] {
        var pieces: [[String]] = [], words: [String] = [], word = "", quote: Character?, hasWord = false
        func endWord() { if hasWord { words.append(word) }; word = ""; hasWord = false }
        func endPiece() { endWord(); if !words.isEmpty { pieces.append(words) }; words = [] }
        var chars = Array(command)[...]
        while let c = chars.popFirst() {
            if let q = quote {
                if c == q { quote = nil } else if c == "\\" && q == "\"", let n = chars.popFirst() { word.append(n) } else { word.append(c) }
                continue
            }
            switch c {
            case "'", "\"": quote = c; hasWord = true
            case "\\": if let n = chars.popFirst() { word.append(n); hasWord = true }
            case " ", "\t": endWord()
            case ";", "|", "&", "\n", "`", "(", ")": endPiece()
            case "$" where chars.first == "(": endPiece()
            default: word.append(c); hasWord = true
            }
        }
        endPiece()
        return pieces
    }

    /// The separators between pieces, in order (`|`, `||`, `&&`, `;`…), one per boundary.
    static func separators(_ command: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: #"\|\||&&|\||;|\n|`|\$\(|\)|&|\("#) else { return [] }
        let s = unquoted(command)
        return re.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { Range($0.range, in: s).map { String(s[$0]) } }
    }

    /// The command with quoted text blanked out, so separators inside quotes don't count.
    static func unquoted(_ command: String) -> String {
        var out = "", quote: Character?
        for c in command {
            if let q = quote { if c == q { quote = nil; out.append(c) } else { out.append("_") }; continue }
            if c == "'" || c == "\"" { quote = c }
            out.append(c)
        }
        return out
    }

    static func expand(_ w: String, home: String) -> String {
        var s = w
        for v in ["${HOME}", "$HOME"] where s.hasPrefix(v) { s = home + s.dropFirst(v.count) }
        if s == "~" || s.hasPrefix("~/") { s = home + s.dropFirst() }
        return s
    }

    static func looksLikePath(_ w: String) -> Bool {
        !w.hasPrefix("-") && (w.contains("/") || w.hasPrefix(".") || w.hasPrefix("~")) && !w.contains("://")
    }
}
