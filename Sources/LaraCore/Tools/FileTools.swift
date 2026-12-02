import Foundation

/// Reading and listing files, behind the path rules.
public enum FileTools {
    static let maxBytes = 200_000
    static let maxEntries = 500

    public static func make(home: String, readOnly: [String] = []) -> [ToolSpec] {
        func classify(_ key: String) -> @Sendable (JSONValue) -> RiskClass {
            { args in
                let path = args[key]?.stringValue ?? ""
                if case .block(let reason) = PathRules.check(path, mode: .read, home: home, readOnly: readOnly).verdict { return .blocked(reason) }
                return .observe
            }
        }

        let read = ToolSpec(
            declaration: ToolDeclaration(
                name: "read_file",
                description: "Read a text file on this Mac. Paths may start with ~. Files holding passwords or keys are off limits.",
                parameters: .object(["path": .string("The file's path, e.g. ~/Documents/notes.txt")], required: ["path"])),
            classify: classify("path"),
            run: { args, _ in
                let path = PathRules.normalize(args["path"]?.stringValue ?? "", home: home)
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir) else { return .failed("I can't find \(path).") }
                if isDir.boolValue { return .failed("That's a folder. List it instead.") }
                let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int) ?? 0
                if size > maxBytes { return .failed("That file is too big to read whole.") }
                guard let data = FileManager.default.contents(atPath: path),
                      let text = String(data: data, encoding: .utf8), !text.contains("\u{0}") else { return .failed("That isn't a text file.") }
                return .ok(text)
            })

        let list = ToolSpec(
            declaration: ToolDeclaration(
                name: "list_files",
                description: "List the files and folders in a folder on this Mac (folders end in /). Hidden files are left out.",
                parameters: .object(["dir": .string("The folder's path, e.g. ~/Downloads")], required: ["dir"])),
            classify: classify("dir"),
            run: { args, _ in
                let dir = PathRules.normalize(args["dir"]?.stringValue ?? "", home: home)
                let url = URL(fileURLWithPath: dir)
                guard let items = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else {
                    return .failed("I can't open the folder \(dir).")
                }
                let names = items.map { u -> String in
                    let folder = (try? u.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                    return u.lastPathComponent + (folder == true ? "/" : "")
                }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
                if names.isEmpty { return .ok("The folder is empty.") }
                var lines = Array(names.prefix(maxEntries))
                if names.count > maxEntries { lines.append("…and \(names.count - maxEntries) more") }
                return .ok(lines.joined(separator: "\n"))
            })

        return [read, list]
    }
}
