import Foundation

/// Turns the shortcut attributes Accessibility gives for a menu item into the text a menu shows ("⌥⌘←").
public enum ShortcutText {
    // AXMenuItemCmdModifiers bits (HIToolbox Menus.h). Command is implied unless `noCommand` is set.
    public static let shift = 1 << 0
    public static let option = 1 << 1
    public static let control = 1 << 2
    public static let noCommand = 1 << 3

    /// The shortcut text, or "" when the item has no key.
    /// - Parameters:
    ///   - char: AXMenuItemCmdChar, if any.
    ///   - glyph: AXMenuItemCmdGlyph, used when `char` is empty (arrows, function keys, Delete…).
    ///   - modifiers: AXMenuItemCmdModifiers.
    public static func display(char: String?, glyph: Int?, modifiers: Int) -> String {
        var key = ""
        if let char, let first = char.unicodeScalars.first, !char.isEmpty {
            key = keyName(first) ?? char.uppercased()
        } else if let glyph, glyph != 0 {
            key = glyphName(glyph) ?? ""
        }
        guard !key.isEmpty else { return "" }
        var text = ""
        if modifiers & control != 0 { text += "⌃" }
        if modifiers & option != 0 { text += "⌥" }
        if modifiers & shift != 0 { text += "⇧" }
        if modifiers & noCommand == 0 { text += "⌘" }
        return text + key
    }

    /// Names for keys AppKit stores as control characters or as its private-use function-key characters.
    static func keyName(_ s: Unicode.Scalar) -> String? {
        switch s.value {
        case 0x20: return "Space"
        case 0x0D, 0x03: return "↩"
        case 0x09: return "⇥"
        case 0x19: return "⇤"
        case 0x08, 0x7F: return "⌫"
        case 0x1B: return "⎋"
        case 0xF700: return "↑"
        case 0xF701: return "↓"
        case 0xF702: return "←"
        case 0xF703: return "→"
        case 0xF704...0xF726: return "F\(s.value - 0xF704 + 1)"
        case 0xF728: return "⌦"
        case 0xF729: return "↖"
        case 0xF72B: return "↘"
        case 0xF72C: return "⇞"
        case 0xF72D: return "⇟"
        default: return nil
        }
    }

    /// Names for the HIToolbox menu glyph codes (kMenu…Glyph).
    static func glyphName(_ g: Int) -> String? {
        switch g {
        case 0x02: return "⇥"
        case 0x03: return "⇤"
        case 0x04: return "⌤"
        case 0x09: return "Space"
        case 0x0A: return "⌦"
        case 0x0B, 0x0C, 0x0D: return "↩"
        case 0x17: return "⌫"
        case 0x1B: return "⎋"
        case 0x1C: return "⌧"
        case 0x62: return "⇞"
        case 0x63: return "⇪"
        case 0x64: return "←"
        case 0x65: return "→"
        case 0x66: return "↖"
        case 0x67: return "Help"
        case 0x68: return "↑"
        case 0x69: return "↘"
        case 0x6A: return "↓"
        case 0x6B: return "⇟"
        case 0x6F...0x7A: return "F\(g - 0x6F + 1)"       // F1–F12
        case 0x87...0x89: return "F\(g - 0x87 + 13)"      // F13–F15
        case 0x8C: return "⏏"
        case 0x8F...0x92: return "F\(g - 0x8F + 16)"      // F16–F19
        default: return nil
        }
    }
}
