import Testing
@testable import MenuTrekKit

/// A menu tree for the path resolver, without Accessibility.
private struct Node: Equatable {
    let title: String
    var items: [Node]? = nil
}

private let bar: [Node] = [
    Node(title: "File", items: [
        Node(title: "New", items: [Node(title: "Text Document"), Node(title: "(with selection)"), Node(title: "(with selection)")]),
        Node(title: "Close Window"),
        Node(title: "Export"),            // a leaf that shares its name with a submenu in Edit
    ]),
    Node(title: "Edit", items: [Node(title: "Export", items: [Node(title: "PDF…")])]),
    Node(title: "Window", items: [Node(title: "notes.txt"), Node(title: "notes.txt")]),
]

private func find(_ key: [String]) -> Result<Node, RunProblem> {
    CommandRunner.find(key, in: bar, title: { $0.title }, children: { $0.items })
}

@Test func exactPathIsFound() throws {
    #expect(try find(["File", "New", "Text Document"]).get().title == "Text Document")
    #expect(try find(["Edit", "Export", "PDF…"]).get().title == "PDF…")
}

@Test func missingStepIsReportedNotGuessed() {
    #expect(find(["File", "New", "Text Documents"]) == .failure(.missing(path: "File ▸ New ▸ Text Documents")))
    #expect(find(["File", "Close"]) == .failure(.missing(path: "File ▸ Close")))           // no prefix matching
    #expect(find(["file", "Close Window"]) == .failure(.missing(path: "file ▸ Close Window")))  // no case folding
}

@Test func duplicateTitlesAreRefused() {
    #expect(find(["File", "New", "(with selection)"]) == .failure(.ambiguous(path: "File ▸ New ▸ (with selection)")))
    #expect(find(["Window", "notes.txt"]) == .failure(.ambiguous(path: "Window ▸ notes.txt")))
}

@Test func leafIsNotTreatedAsSubmenu() {
    #expect(find(["File", "Export", "PDF…"]) == .failure(.missing(path: "File ▸ Export ▸ PDF…")))
}

@Test func emptyKeyFindsNothing() {
    #expect(find([]) == .failure(.missing(path: "")))
}

@Test func problemsSayWhatHappened() {
    #expect(RunProblem.unavailable(title: "Save").message == "“Save” isn't available right now.")
    #expect(RunProblem.appGone(app: "BBEdit").message == "BBEdit has quit.")
}

@Test func cancelledFlagStaysSet() {
    let flag = CancelFlag()
    #expect(!flag.isCancelled)
    flag.cancel()
    #expect(flag.isCancelled)
}

@Test func noProcessIsNeverRunning() {
    #expect(!MenuReader.isRunning(0))
    #expect(!MenuReader.isRunning(-1))
}
