import Testing
import ApplicationServices
@testable import MenuTrekKit

@Test func foldRemovesCaseAccentsWidthAndEllipses() {
    #expect(SearchText.fold("Save As…") == "save as")
    #expect(SearchText.fold("Export...") == "export")
    #expect(SearchText.fold("ÉLAN  vital") == "elan vital")
    #expect(SearchText.fold("ＡＢＣ") == "abc")
}

@Test func nonLatinTitlesGetALatinSpelling() {
    let v = SearchText.variants("ファイル")
    #expect(v.count == 2)
    #expect(v[0] == "ファイル")
    #expect(v[1] == "fairu")
    #expect(SearchText.variants("Файл").last == "fajl")
    #expect(SearchText.variants("File") == ["file"])
}

@Test func transliteratedQueryFindsNonLatinCommand() {
    let c = MenuCommand(id: 0, title: "ファイル", path: [])
    #expect(Matcher.rank([c], query: "fairu").count == 1)
    #expect(Matcher.rank([c], query: "ファイル").count == 1)
}

@Test func shortcutModifiersInMenuOrder() {
    #expect(ShortcutText.display(char: "s", glyph: nil, modifiers: 0) == "⌘S")
    #expect(ShortcutText.display(char: "S", glyph: nil, modifiers: ShortcutText.shift) == "⇧⌘S")
    let all = ShortcutText.shift | ShortcutText.option | ShortcutText.control
    #expect(ShortcutText.display(char: "n", glyph: nil, modifiers: all) == "⌃⌥⇧⌘N")
    #expect(ShortcutText.display(char: "c", glyph: nil, modifiers: ShortcutText.control | ShortcutText.noCommand) == "⌃C")
}

@Test func shortcutGlyphsAndFunctionKeys() {
    #expect(ShortcutText.display(char: nil, glyph: 0x17, modifiers: 0) == "⌘⌫")
    #expect(ShortcutText.display(char: nil, glyph: 0x68, modifiers: ShortcutText.option) == "⌥⌘↑")
    #expect(ShortcutText.display(char: nil, glyph: 0x6F, modifiers: ShortcutText.noCommand) == "F1")
    #expect(ShortcutText.display(char: nil, glyph: 0x7A, modifiers: ShortcutText.noCommand) == "F12")
    #expect(ShortcutText.display(char: "\u{F700}", glyph: nil, modifiers: 0) == "⌘↑")
    #expect(ShortcutText.display(char: " ", glyph: nil, modifiers: ShortcutText.control) == "⌃⌘Space")
}

@Test func noKeyMeansNoShortcut() {
    #expect(ShortcutText.display(char: nil, glyph: nil, modifiers: ShortcutText.shift) == "")
    #expect(ShortcutText.display(char: "", glyph: 0, modifiers: 0) == "")
}

@Test func snapshotRefusesAStaleCommand() {
    let c = MenuCommand(id: 0, title: "New", path: ["File"])
    let other = MenuCommand(id: 0, title: "Open", path: ["File"])
    let snap = MenuSnapshot(pid: 1, appName: "Test", commands: [c],
                            elements: [ElementRef(AXUIElementCreateApplication(1))])
    #expect(snap.element(for: c) != nil)
    #expect(snap.element(for: other) == nil)                  // same id, different item: never pressed
}

@Test func paths() {
    let c = MenuCommand(id: 0, title: "PDF…", path: ["File", "Export"])
    #expect(c.pathText == "File ▸ Export")
    #expect(c.fullPath == "File ▸ Export ▸ PDF…")
}
