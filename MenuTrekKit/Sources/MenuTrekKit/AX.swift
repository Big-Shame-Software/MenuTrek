import ApplicationServices
import Foundation

/// Small, checked wrappers around the public Accessibility C API. Every value is type-checked before it is cast, and a
/// missing or unsupported attribute is nil, never a crash.
enum AX {
    static let menuBar = kAXMenuBarAttribute as String
    static let children = kAXChildrenAttribute as String
    static let role = kAXRoleAttribute as String
    static let title = kAXTitleAttribute as String
    static let description = kAXDescriptionAttribute as String
    static let enabled = kAXEnabledAttribute as String
    static let cmdChar = kAXMenuItemCmdCharAttribute as String
    static let cmdGlyph = kAXMenuItemCmdGlyphAttribute as String
    static let cmdModifiers = kAXMenuItemCmdModifiersAttribute as String
    static let markChar = kAXMenuItemMarkCharAttribute as String

    static let menuRole = kAXMenuRole as String
    static let menuItemRole = kAXMenuItemRole as String
    static let menuBarItemRole = kAXMenuBarItemRole as String

    /// The attributes read for every menu item, in one round trip per item.
    static let itemAttributes = [role, title, description, enabled, cmdChar, cmdGlyph, cmdModifiers, markChar, children]

    /// Sets how long any one Accessibility request from this process may wait for an app to answer.
    static func setGlobalTimeout(_ seconds: Float) {
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), seconds)
    }

    static func copy(_ element: AXUIElement, _ name: String) -> (CFTypeRef?, AXError) {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return (err == .success ? value : nil, err)
    }

    /// Several attributes at once. A slot is nil when the app gave no value or an error for it.
    static func copyMany(_ element: AXUIElement, _ names: [String]) -> ([CFTypeRef?], AXError) {
        var out: CFArray?
        let err = AXUIElementCopyMultipleAttributeValues(element, names as CFArray, AXCopyMultipleAttributeOptions(rawValue: 0), &out)
        guard err == .success, let array = out as? [CFTypeRef], array.count == names.count else {
            return (Array(repeating: nil, count: names.count), err)
        }
        return (array.map { isError($0) ? nil : $0 }, .success)
    }

    static func isError(_ v: CFTypeRef) -> Bool {
        CFGetTypeID(v) == AXValueGetTypeID() && AXValueGetType(v as! AXValue) == .axError
    }

    static func string(_ v: CFTypeRef?) -> String? {
        guard let v, CFGetTypeID(v) == CFStringGetTypeID() else { return nil }
        return (v as! CFString) as String
    }

    static func int(_ v: CFTypeRef?) -> Int? {
        guard let v, CFGetTypeID(v) == CFNumberGetTypeID() else { return nil }
        return (v as! NSNumber).intValue
    }

    static func bool(_ v: CFTypeRef?) -> Bool? {
        guard let v else { return nil }
        if CFGetTypeID(v) == CFBooleanGetTypeID() { return CFBooleanGetValue((v as! CFBoolean)) }
        return int(v).map { $0 != 0 }
    }

    static func element(_ v: CFTypeRef?) -> AXUIElement? {
        guard let v, CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    static func elements(_ v: CFTypeRef?) -> [AXUIElement] {
        guard let v, CFGetTypeID(v) == CFArrayGetTypeID() else { return [] }
        return ((v as! CFArray) as [AnyObject]).compactMap { element($0 as CFTypeRef) }
    }

    /// The first child with the menu role: what a menu bar item or a submenu item opens.
    static func submenu(of children: [AXUIElement]) -> AXUIElement? {
        children.first { string(copy($0, role).0) == menuRole }
    }
}
