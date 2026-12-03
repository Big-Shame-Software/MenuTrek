import Foundation

/// Which key combinations MenuTrek will take as its system-wide shortcut. A registered shortcut is taken from every
/// app, so combinations people type or use everywhere are refused.
public enum ShortcutRule {
    public struct Modifiers: OptionSet, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let command = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let control = Modifiers(rawValue: 4)
        public static let shift = Modifiers(rawValue: 8)
    }

    /// Keys with a name rather than a character. They may be used with any modifier, Option alone included
    /// (⌥Space, the default, gives up typing a non-breaking space with ⌥Space; D-0015).
    static let namedKeys: Set<String> = ["Space", "↩", "⇥", "⌫", "⌦", "←", "→", "↓", "↑", "↖", "↘", "⇞", "⇟"]

    /// Why `key` with `modifiers` can't be the shortcut, or nil when it can.
    /// - Parameter key: the key's name as the recorder shows it ("P", "Space", "F5").
    public static func problem(key: String, modifiers: Modifiers) -> String? {
        if key.isEmpty { return "That key can't be used." }
        if isFunctionKey(key) { return nil }
        if modifiers.intersection([.command, .control]).isEmpty {
            if modifiers.contains(.option) && namedKeys.contains(key) { return nil }
            return modifiers.contains(.option)
                ? "Option with a letter types special characters. Add ⌘ or ⌃, or use Option with Space."
                : "Include ⌘ or ⌃, or use a function key."
        }
        if modifiers == .command && (key == "⇥" || key == "`") { return "macOS uses that shortcut to switch apps and windows." }
        if modifiers == .command && key == "Space" { return "macOS uses ⌘Space for Spotlight." }
        if modifiers == [.command, .control] && key == "Space" { return "macOS uses ⌃⌘Space for the Character Viewer." }
        if modifiers == .control && key == "Space" { return "macOS uses ⌃Space to change input source." }
        if !namedKeys.contains(key) && (modifiers == .command || modifiers == [.command, .shift]) {
            return "Apps use ⌘ and ⇧⌘ with a letter for their own commands. Add ⌥ or ⌃."
        }
        return nil
    }

    static func isFunctionKey(_ key: String) -> Bool {
        guard key.count > 1, key.hasPrefix("F"), let n = Int(key.dropFirst()) else { return false }
        return (1...19).contains(n)
    }
}
