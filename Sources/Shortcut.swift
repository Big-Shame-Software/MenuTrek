import AppKit
import Carbon.HIToolbox
import MenuTrekKit

struct ShortcutRefusal: Error { let message: String }

/// The key combination that opens the palette. Stored in UserDefaults as JSON under `shortcut`.
struct Shortcut: Codable, Equatable {
    var keyCode: UInt16
    /// NSEvent.ModifierFlags raw value, limited to ⌘ ⌥ ⌃ ⇧.
    var modifiers: UInt
    /// The key's name as shown ("Space", "P", "F5").
    var key: String

    static let relevant: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    /// ⌥Space: one easy chord (owner's choice, D-0015). It takes ⌥Space's non-breaking space from every app.
    static let standard = Shortcut(keyCode: UInt16(kVK_Space), modifiers: NSEvent.ModifierFlags.option.rawValue, key: "Space")

    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers).intersection(Self.relevant) }

    var display: String {
        var s = ""
        if flags.contains(.control) { s += "⌃" }
        if flags.contains(.option) { s += "⌥" }
        if flags.contains(.shift) { s += "⇧" }
        if flags.contains(.command) { s += "⌘" }
        return s + key
    }

    var carbonModifiers: UInt32 {
        var m: UInt32 = 0
        if flags.contains(.command) { m |= UInt32(cmdKey) }
        if flags.contains(.option) { m |= UInt32(optionKey) }
        if flags.contains(.control) { m |= UInt32(controlKey) }
        if flags.contains(.shift) { m |= UInt32(shiftKey) }
        return m
    }

    /// A shortcut from a key press in the recorder, or why that combination can't be used (`ShortcutRule`).
    static func from(event: NSEvent) -> Result<Shortcut, ShortcutRefusal> {
        let flags = event.modifierFlags.intersection(Self.relevant)
        let name = Self.keyName(event)
        var mods: ShortcutRule.Modifiers = []
        if flags.contains(.command) { mods.insert(.command) }
        if flags.contains(.option) { mods.insert(.option) }
        if flags.contains(.control) { mods.insert(.control) }
        if flags.contains(.shift) { mods.insert(.shift) }
        if let problem = ShortcutRule.problem(key: name, modifiers: mods) { return .failure(ShortcutRefusal(message: problem)) }
        return .success(Shortcut(keyCode: event.keyCode, modifiers: flags.rawValue, key: name))
    }

    init(keyCode: UInt16, modifiers: UInt, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key
    }

    static func keyName(_ event: NSEvent) -> String {
        let named: [Int: String] = [
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_DownArrow: "↓", kVK_UpArrow: "↑",
            kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7",
            kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
            kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15", kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19",
        ]
        if let n = named[Int(event.keyCode)] { return n }
        if event.keyCode == UInt16(kVK_Escape) { return "" }
        return (event.characters(byApplyingModifiers: []) ?? "").uppercased()
    }

    // MARK: Stored setting

    static let defaultsKey = "shortcut"

    static func load() -> Shortcut {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let s = try? JSONDecoder().decode(Shortcut.self, from: data) else { return .standard }
        return s
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.defaultsKey) }
    }
}

/// The system-wide shortcut, through the Carbon hot key API. It needs no Input Monitoring permission and never sees
/// any other key press.
@MainActor
final class HotKey {
    static let shared = HotKey()
    var onPress: (() -> Void)?
    private var ref: EventHotKeyRef?
    private var handlerInstalled = false

    /// Registers `shortcut`, replacing any earlier one. Returns noErr, or the Carbon error (another app may hold it).
    @discardableResult
    func register(_ shortcut: Shortcut) -> OSStatus {
        unregister()
        installHandler()
        var newRef: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x4D54_726B), id: 1)          // 'MTrk'
        let status = RegisterEventHotKey(UInt32(shortcut.keyCode), shortcut.carbonModifiers, id,
                                         GetApplicationEventTarget(), 0, &newRef)
        if status == noErr { ref = newRef }
        return status
    }

    func unregister() {
        if let ref { UnregisterEventHotKey(ref) }
        ref = nil
    }

    private func installHandler() {
        guard !handlerInstalled else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { HotKey.shared.onPress?() } }
            return noErr
        }, 1, &spec, nil, nil)
        handlerInstalled = true
    }
}
