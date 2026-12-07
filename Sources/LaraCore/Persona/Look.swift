/// A character the owner picks for Lara: her orb, voice and way of talking. Her name never changes.
public enum Look: String, Codable, Sendable, CaseIterable {
    case calm, commander, butler

    public var title: String { rawValue.capitalized }
    public var voice: String {
        switch self {
        case .calm: return "af_heart"
        case .commander: return "bm_lewis"
        case .butler: return "bm_george"
        }
    }
    public var speed: Double {
        switch self {
        case .calm: return 1.0
        case .commander: return 1.05
        case .butler: return 0.95
        }
    }
    /// How she talks in this look, in place of the usual tone. nil: as the persona settings say.
    var tone: String? {
        switch self {
        case .calm: return nil
        case .commander: return "Short and firm, like a commanding officer who is on the owner's side: no jokes, no softening, never rude or insulting."
        case .butler: return "Polite and formal, like a good butler: measured and courteous, no slang or teasing."
        }
    }
}
