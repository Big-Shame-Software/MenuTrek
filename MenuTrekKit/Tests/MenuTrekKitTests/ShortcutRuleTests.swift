import Testing
@testable import MenuTrekKit

private func ok(_ key: String, _ m: ShortcutRule.Modifiers) -> Bool { ShortcutRule.problem(key: key, modifiers: m) == nil }

@Test func theDefaultIsAllowed() {
    #expect(ok("Space", .option))                // ⌥Space, the built-in default
    #expect(ok("P", [.control, .option, .shift, .command]))
}

@Test func optionWorksWithNamedKeys() {
    #expect(ok("Space", [.option, .shift]))
    #expect(ok("↩", .option))
    #expect(ok("↓", .option))
}

@Test func lettersNeedMoreThanCommand() {
    #expect(!ok("C", .command))                  // would take Copy from every app
    #expect(!ok("S", [.command, .shift]))        // Save As in many apps
    #expect(ok("P", [.command, .option]))
    #expect(ok("P", [.command, .control]))
    #expect(ok("P", .control))
}

@Test func optionAloneIsRefused() {
    #expect(!ok("E", .option))                   // dead key for accents
    #expect(!ok("E", [.option, .shift]))
    #expect(!ok("P", []))
    #expect(!ok("Space", .shift))
    #expect(!ok("Space", []))
    #expect(ShortcutRule.problem(key: "E", modifiers: .option) == "Option with a letter types special characters. Add ⌘ or ⌃, or use Option with Space.")
}

@Test func systemShortcutsAreRefused() {
    #expect(!ok("Space", .command))
    #expect(!ok("Space", .control))
    #expect(!ok("Space", [.command, .control]))
    #expect(!ok("⇥", .command))
    #expect(!ok("`", .command))
}

@Test func functionKeysWorkAlone() {
    #expect(ok("F5", []))
    #expect(ok("F19", [.shift]))
    #expect(!ok("F", []))                        // the letter F is not a function key
    #expect(!ok("F20", []))
}

@Test func namedKeysWorkWithCommand() {
    #expect(ok("↩", .command))
    #expect(ok("Space", [.command, .option]))
}
