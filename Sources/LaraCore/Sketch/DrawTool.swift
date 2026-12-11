import Foundation

/// Lara's `draw` tool: she draws on her board while she explains, like a tutor at a whiteboard.
public enum DrawTool {
    public static func rule(_ owner: String) -> String { "- When \(owner) asks you to explain, teach, or show how something works, or ask a doubt that a picture makes clearer, draw it on your board (draw) and then talk through it part by part, in the drawing's order. To teach a whole subject (\"teach me Python basics\"), first draw a roadmap of 4 to 8 topics, say in a line what they'll learn and that you'll start with the first, then ask if they're ready; on yes or \"next\", draw that topic and teach it with an example, then offer the next one. Quick answers need no drawing." }

    public static func make(_ board: SketchShower) -> ToolSpec {
        ToolSpec(
            declaration: ToolDeclaration(
                name: "draw",
                description: """
                    Draw on your board, in the middle of the owner's screen, while you explain. You only say what is in the drawing; it is laid out and drawn for you in pencil, each part as you talk about it. Pick the kind that fits: flow (2-7 steps in order), cycle (3-6 steps that loop back), tree (2-10 parts: part 0 is the top, the others name their parent), compare (2-3 columns; detail = the points split by ;), sequence (1-8 messages, each label "Who → Whom: what", at most 4 who's), roadmap (3-8 topics of a lesson plan; current = the one they're on, from 0), code (code = the code, at most 16 short lines; 1-6 parts each about some lines, like "2-3"), scene (1-5 things drawn as little pictures, prop from: \(Sketch.props.joined(separator: ", ")); detail = words on the arrow to the next one). Labels: a few words (at most 32 characters). say: what you'll say about that part, one or two short sentences, in the order you'll say them. Set close to true to take the drawing away.
                    """,
                parameters: .object([
                    "kind": .string("the kind of drawing", oneOf: Sketch.Kind.allCases.map(\.rawValue)),
                    "title": .string("a short title, at most 48 characters"),
                    "parts": .array(of: .object([
                        "label": .string("a few words"),
                        "say": .string("what you'll say about it"),
                        "detail": .string("flow/tree: a short note; compare: points split by ;; scene: words on the arrow to the next; code: a short note"),
                        "parent": .integer("tree only: the part it hangs from"),
                        "lines": .string("code only: the lines it is about, like 2-3"),
                        "prop": .string("scene only: what little picture to draw"),
                    ], required: ["label", "say"]), "the parts, in the order you'll talk about them"),
                    "code": .string("code only: the code, lines split by newlines"),
                    "current": .integer("roadmap only: the topic they're on, from 0"),
                    "close": .boolean("true to take the drawing away"),
                ], required: [])),
            classify: { _ in .observe },
            run: { a, _ in
                if a["close"]?.boolValue == true {
                    await board.close()
                    return .ok("The board is clear.")
                }
                do {
                    let s = try SketchReader.read(a.objectValue ?? [:])
                    guard await board.show(s) else { return .failed("The drawing couldn't be shown. Explain it in words.") }
                    let next = s.kind == .roadmap ? " Then ask if they're ready to start." : ""
                    return .ok("The drawing is on the board and draws itself as you talk. Now explain it out loud, part by part in the same order, using what you planned to say for each; don't describe the drawing itself or read the labels as a list.\(next)")
                } catch let refused as SketchReader.Refused {
                    return .failed("Nothing was drawn. \(refused.why) Fix it and draw again, or just explain in words.")
                }
            })
    }
}
