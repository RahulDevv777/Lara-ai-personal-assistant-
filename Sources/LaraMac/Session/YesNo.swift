import Foundation

/// Getting a yes or no from the owner by voice without ever waiting forever.
public enum YesNo {
    /// Asks up to `tries` times. No clear answer (silence, mumbling, no mic) counts as no.
    public static func byVoice(_ question: String, tries: Int = 2, isolation: isolated (any Actor)? = #isolation,
                               ask: (String) async -> Bool?) async -> Bool {
        for n in 0..<tries {
            if Task.isCancelled { return false }
            if let yes = await ask(n == 0 ? question : "Sorry, I didn't catch that. \(question) Yes or no?") { return yes }
        }
        return false
    }
}
