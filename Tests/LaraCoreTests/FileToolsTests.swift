import Foundation
import Testing
@testable import LaraCore

@Test func readFileBlocksSecretsAndReadsText() async throws {
    let tools = FileTools.make(home: NSHomeDirectory())
    let read = try #require(tools.first { $0.name == "read_file" })
    #expect(read.classify(.object(["path": .string("~/.ssh/id_rsa")])).isBlocked)
    let f = FileManager.default.temporaryDirectory.appendingPathComponent("lara-\(UUID()).txt")
    defer { try? FileManager.default.removeItem(at: f) }
    try "hello".write(to: f, atomically: true, encoding: .utf8)
    #expect(read.classify(.object(["path": .string(f.path)])) == .observe)
    #expect(try await read.run(.object(["path": .string(f.path)]), ToolContext(turn: 1, callID: "c")) == .ok("hello"))
}

@Test func readFileRejectsBinary() async throws {
    let read = try #require(FileTools.make(home: NSHomeDirectory()).first { $0.name == "read_file" })
    let f = FileManager.default.temporaryDirectory.appendingPathComponent("lara-\(UUID()).bin")
    defer { try? FileManager.default.removeItem(at: f) }
    try Data([0xFF, 0xFE, 0x00, 0xC3]).write(to: f)
    #expect(try await read.run(.object(["path": .string(f.path)]), ToolContext(turn: 1, callID: "c")) == .failed("That isn't a text file."))
}

@Test func listFilesMarksFolders() async throws {
    let list = try #require(FileTools.make(home: NSHomeDirectory()).first { $0.name == "list_files" })
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("lara-\(UUID())")
    defer { try? FileManager.default.removeItem(at: dir) }
    try FileManager.default.createDirectory(at: dir.appendingPathComponent("sub"), withIntermediateDirectories: true)
    try "x".write(to: dir.appendingPathComponent("b.txt"), atomically: true, encoding: .utf8)
    #expect(try await list.run(.object(["dir": .string(dir.path)]), ToolContext(turn: 1, callID: "c")) == .ok("b.txt\nsub/"))
}
