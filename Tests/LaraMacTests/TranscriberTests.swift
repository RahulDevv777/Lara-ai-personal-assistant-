import Foundation
import Testing
@testable import LaraMac

// BUGS #30: Whisper was read from ~/Documents, whose permission resets on every reinstall, and checked
// online at each launch; when either failed she had no ears. It now loads offline from Lara's own folder.
@Test func whisperLoadsFromLarasOwnFolderWhenPresent() throws {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("lara-hf-\(UUID())")
    defer { try? FileManager.default.removeItem(at: base) }
    #expect(WhisperTranscriber.localModel(base: base, model: "m1") == nil)
    let folder = base.appendingPathComponent("models/argmaxinc/whisperkit-coreml/openai_whisper-m1")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    #expect(WhisperTranscriber.localModel(base: base, model: "m1") == folder.path)
    #expect(!WhisperTranscriber.defaultBase.path.contains("/Documents/"))
    #expect(WhisperTranscriber.defaultBase.path.contains("Application Support/Lara"))
}
