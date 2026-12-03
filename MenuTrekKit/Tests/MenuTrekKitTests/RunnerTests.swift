import Testing
@testable import MenuTrekKit

/// A menu tree for the path resolver, without Accessibility.
private struct Node: Equatable {
    let title: String
    var shortcut = ""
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

/// Finds a path of plain titles (no twin information), as a command without twins would.
private func find(_ key: [String], in top: [Node] = bar) -> Result<Node, RunProblem> {
    find(key.map { Step(title: $0) }, in: top)
}

private func find(_ route: [Step], in top: [Node]) -> Result<Node, RunProblem> {
    CommandRunner.find(route, in: top, title: { $0.title }, shortcut: { $0.shortcut }, children: { $0.items }).map(\.node)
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
    #expect(find(["File", "New", "(with selection)"]) == .failure(.changed(path: "File ▸ New ▸ (with selection)")))
    #expect(find(["Window", "notes.txt"]) == .failure(.changed(path: "Window ▸ notes.txt")))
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

// MARK: Twins

/// The route a menu read would record for the item at `index` of `items` under one top-level menu.
private func route(_ menu: String, _ items: [Node], _ index: Int) -> [Step] {
    [Step(title: menu), Twins.steps(for: items.map { ($0.title, $0.shortcut) })[index]]
}

@Test func twinsWithDifferentShortcutsAreFoundByShortcut() throws {
    // Finder's Go ▸ Enclosing Folder: ⌘↑ and its Option alternate ⌥⌘↑.
    let go = [Node(title: "Back"), Node(title: "Enclosing Folder", shortcut: "⌘↑"), Node(title: "Enclosing Folder", shortcut: "⌥⌘↑")]
    let top = [Node(title: "Go", items: go)]
    #expect(try find(route("Go", go, 2), in: top).get() == go[2])
    #expect(try find(route("Go", go, 1), in: top).get() == go[1])
}

@Test func repeatedGroupsAreFoundByPositionWhenUnchanged() throws {
    // Xcode's Writing Direction: Default / Left to Right / Right to Left under "Paragraph" and again under "Selection".
    let wd = ["Paragraph", "Default", "Left to Right", "Selection", "Default", "Left to Right"].map { Node(title: $0) }
    let top = [Node(title: "Format", items: wd)]
    let second = route("Format", wd, 4)
    #expect(second[1].anchor == "Selection")
    #expect(try find(second, in: top).get() == wd[4])
    #expect(try find(route("Format", wd, 1), in: top).get() == wd[1])
}

@Test func changedTwinGroupIsRefused() {
    let wd = ["Paragraph", "Default", "Selection", "Default"].map { Node(title: $0) }
    let saved = route("Format", wd, 3)
    // A third "Default" appeared: the group changed size, so position no longer proves which one was meant.
    let grown = ["Paragraph", "Default", "Selection", "Default", "Document", "Default"].map { Node(title: $0) }
    #expect(find(saved, in: [Node(title: "Format", items: grown)]) == .failure(.changed(path: "Format ▸ Default")))
    // Same size, but the item above it is different now.
    let moved = ["Paragraph", "Default", "Document", "Default"].map { Node(title: $0) }
    #expect(find(saved, in: [Node(title: "Format", items: moved)]) == .failure(.changed(path: "Format ▸ Default")))
}

@Test func plainPathToATwinIsStillRefused() {
    #expect(find(["File", "New", "(with selection)"]) == .failure(.changed(path: "File ▸ New ▸ (with selection)")))
}

@Test func groupsAreAnchoredOnTheirHeading() {
    // Every item of a repeated group is told apart by the group's heading, not just the first.
    let steps = Twins.steps(for: [("Paragraph", ""), ("Default", ""), ("Left to Right", ""),
                                  ("Selection", ""), ("Default", ""), ("Left to Right", "")])
    #expect(steps[2].hint == "after “Paragraph”")
    #expect(steps[5].hint == "after “Selection”")
}

@Test func twinStepsAndHints() {
    let steps = Twins.steps(for: [("Paragraph", ""), ("Default", ""), ("Selection", ""), ("Default", ""),
                                  ("Compress", ""), ("Compress", ""), ("Open", "⌘O")])
    #expect(steps[0].hint == nil)                                   // unique
    #expect(steps[1].hint == "after “Paragraph”")
    #expect(steps[3].hint == "after “Selection”")
    #expect(steps[3].ordinal == 1 && steps[3].twins == 2)
    #expect(steps[4].hint == "1 of 2")                              // neighbours share the item above them
    #expect(steps[5].hint == "2 of 2")
    #expect(steps[6].hint == nil)
    let alt = Twins.steps(for: [("Enclosing Folder", "⌘↑"), ("Enclosing Folder", "⌥⌘↑")])
    #expect(alt[0].hint == nil && alt[1].hint == nil)               // the shortcut already tells them apart
}

@Test func commandsWithoutTwinsKeepTheirIdentity() {
    // Usage history is keyed on this, so a command with no twins must keep the plain path-and-title key.
    let plain = MenuCommand(id: 0, title: "Save", path: ["File"], shortcut: "⌘S")
    #expect(plain.key == ["File", "Save"])
    let steps = Twins.steps(for: [("Compress", ""), ("Compress", "")])
    let a = MenuCommand(id: 0, route: [Step(title: "File"), steps[0]])
    let b = MenuCommand(id: 1, route: [Step(title: "File"), steps[1]])
    #expect(a.key != b.key)
    #expect(a.detailText == "File · 1 of 2")
    let usage = UsageHistory(salt: "00")
    #expect(usage.key(app: "x", command: a) != usage.key(app: "x", command: b))
}

@Test func anchorWordsFindATwin() {
    let steps = Twins.steps(for: [("Paragraph", ""), ("Default", ""), ("Selection", ""), ("Default", "")])
    let first = MenuCommand(id: 0, route: [Step(title: "Format"), steps[1]])
    let second = MenuCommand(id: 1, route: [Step(title: "Format"), steps[3]])
    #expect(Matcher.rank([first, second], query: "default selection").map(\.id) == [1])
}

@Test func refoundTwinReportsItsPosition() throws {
    let go = [Node(title: "Back"), Node(title: "Enclosing Folder", shortcut: "⌘↑"), Node(title: "Enclosing Folder", shortcut: "⌥⌘↑")]
    let r = route("Go", go, 2)
    let found = try CommandRunner.find(r, in: [Node(title: "Go", items: go)], title: { $0.title }, shortcut: { $0.shortcut },
                                       children: { $0.items }).get()
    #expect(found.index == r[1].position)
}

// MARK: Twins, with routes written out by hand (not computed by Twins.steps, which find itself uses)

private func step(_ title: String, _ shortcut: String = "", same: Int, ordinal: Int = 0, twins: Int = 1,
                  anchor: String? = nil, unique: Bool = true, position: Int = 0) -> Step {
    Step(title: title, shortcut: shortcut, sameTitle: same, ordinal: ordinal, twins: twins, anchor: anchor,
         anchorUnique: unique, position: position)
}

private func findIn(_ route: [Step], _ top: [Node], allowPosition: Bool = true) -> Result<Node, RunProblem> {
    CommandRunner.find(route, in: top, allowPosition: allowPosition, title: { $0.title }, shortcut: { $0.shortcut },
                       children: { $0.items }).map(\.node)
}

@Test func twinThatIsNowAloneIsRefused() {
    // "Default" under "Selection" was chosen; the Selection group has gone, leaving the one under "Paragraph".
    let route = [Step(title: "Format"), step("Default", same: 2, ordinal: 1, twins: 2, anchor: "Selection")]
    let now = [Node(title: "Format", items: ["Paragraph", "Default"].map { Node(title: $0) })]
    #expect(findIn(route, now) == .failure(.changed(path: "Format ▸ Default")))
}

@Test func alternateWhoseSiblingVanishedIsRefused() {
    // The ⌥⌘↑ alternate was chosen; now only the ⌘↑ item remains.
    let route = [Step(title: "Go"), step("Enclosing Folder", "⌥⌘↑", same: 2, anchor: "Back")]
    let now = [Node(title: "Go", items: [Node(title: "Back"), Node(title: "Enclosing Folder", shortcut: "⌘↑")])]
    #expect(findIn(route, now) == .failure(.changed(path: "Go ▸ Enclosing Folder")))
}

@Test func identicalTwinThatGainedAShortcutIsRefused() {
    // Two identical "Compress" items were read; now one has a shortcut, so the remaining plain one may be the other.
    let route = [Step(title: "File"), step("Compress", same: 2, ordinal: 1, twins: 2, anchor: "Info")]
    let now = [Node(title: "File", items: [Node(title: "Info"), Node(title: "Compress"), Node(title: "Compress", shortcut: "⌘K")])]
    #expect(findIn(route, now) == .failure(.changed(path: "File ▸ Compress")))
}

@Test func loneItemThatGainedATwinIsRefused() {
    let route = [Step(title: "File"), Step(title: "Save", shortcut: "⌘S")]
    let now = [Node(title: "File", items: [Node(title: "Save", shortcut: "⌘S"), Node(title: "Save", shortcut: "⌥⌘S")])]
    #expect(findIn(route, now) == .failure(.changed(path: "File ▸ Save")))
}

@Test func positionIsUsedOnlyWhenAllowed() {
    let items = [Node(title: "Info"), Node(title: "Compress"), Node(title: "Compress")]
    let route = [Step(title: "File"), step("Compress", same: 2, ordinal: 1, twins: 2, anchor: "Info")]
    let top = [Node(title: "File", items: items)]
    #expect(findIn(route, top) == .success(items[2]))
    #expect(findIn(route, top, allowPosition: false) == .failure(.changed(path: "File ▸ Compress")))
}

@Test func shortcutDecidesBetweenAlternates() {
    let items = [Node(title: "Back"), Node(title: "Enclosing Folder", shortcut: "⌘↑"), Node(title: "Enclosing Folder", shortcut: "⌥⌘↑")]
    let route = [Step(title: "Go"), step("Enclosing Folder", "⌥⌘↑", same: 2, anchor: "Back")]
    // Position isn't needed for these, so it works even when position isn't allowed.
    #expect(findIn(route, [Node(title: "Go", items: items)], allowPosition: false) == .success(items[2]))
}

@Test func twinsAtTwoLevels() {
    // Window ▸ Move & Resize (twice, told apart by shortcut… none: by position) ▸ Quarters (twice).
    let inner = [Node(title: "Halves"), Node(title: "Quarters"), Node(title: "Bottom"), Node(title: "Quarters")]
    let other = [Node(title: "Quarters")]
    let window = [Node(title: "Minimize"), Node(title: "Move & Resize", items: other), Node(title: "Move & Resize", items: inner)]
    let route = [Step(title: "Window"), step("Move & Resize", same: 2, ordinal: 1, twins: 2, anchor: "Minimize"),
                 step("Quarters", same: 2, ordinal: 1, twins: 2, anchor: "Bottom")]
    #expect(findIn(route, [Node(title: "Window", items: window)]) == .success(inner[3]))
}

@Test func twinStepsComputedFromAMenu() {
    // Hand-written expectations for Twins.steps itself.
    let s = Twins.steps(for: [("Back", "⌘["), ("Compress", ""), ("Compress", ""), ("Info", ""), ("Compress", "⌘K")])
    #expect(s[1] == step("Compress", same: 3, ordinal: 0, twins: 2, anchor: "Back", unique: false))
    #expect(s[2] == step("Compress", same: 3, ordinal: 1, twins: 2, anchor: "Back", unique: false))
    #expect(s[4] == step("Compress", "⌘K", same: 3, ordinal: 0, twins: 1, anchor: "Info"))
    #expect(s[1].anchorUnique == false && s[1].hint == "1 of 2")
    #expect(s[4].keyPart == "Compress\u{1F}⌘K")
}
