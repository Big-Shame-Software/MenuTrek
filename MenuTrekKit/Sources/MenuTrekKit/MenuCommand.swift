import ApplicationServices
import Foundation

/// One menu item that does something when chosen: a leaf of the front app's menu tree.
///
/// A command is identified by its app and its route (menu path and title, plus what tells twins apart; see `Step`),
/// never by its title alone: two menus can hold items with the same name ("Show All" in View and in Window), and one
/// menu can hold two. `id` is its position in the snapshot it came from, so it is only meaningful inside that snapshot.
public struct MenuCommand: Identifiable, Hashable, Sendable {
    public let id: Int
    /// The item's title as the app shows it.
    public let title: String
    /// The menus above the item, top-level menu first. It does not include `title`.
    public let path: [String]
    /// Every step from the top-level menu to the item, the item last.
    public let route: [Step]
    /// The keyboard shortcut as the menu shows it ("⇧⌘S"), or "" when it has none.
    public let shortcut: String
    public let isEnabled: Bool
    /// True when the item shows a checkmark (or another mark) beside it.
    public let isChecked: Bool
    /// Folded text the search compares against (see `SearchText`).
    public let search: SearchKey

    /// A command with no twins anywhere on its route.
    public init(id: Int, title: String, path: [String], shortcut: String = "", isEnabled: Bool = true, isChecked: Bool = false) {
        self.init(id: id, route: path.map { Step(title: $0) } + [Step(title: title, shortcut: shortcut)],
                  isEnabled: isEnabled, isChecked: isChecked)
    }

    public init(id: Int, route: [Step], isEnabled: Bool = true, isChecked: Bool = false) {
        precondition(!route.isEmpty, "a command needs at least its own step")
        self.id = id
        self.route = route
        self.title = route[route.count - 1].title
        self.path = route.dropLast().map(\.title)
        self.shortcut = route[route.count - 1].shortcut
        self.isEnabled = isEnabled
        self.isChecked = isChecked
        let leaf = route[route.count - 1]
        // A twin told apart by the item above it can be found by that item's name too.
        let extra = (leaf.hint != nil && leaf.anchorUnique) ? leaf.anchor.map { [$0] } ?? [] : []
        self.search = SearchKey(title: title, path: path + extra)
    }

    /// What tells this command apart from an identical one in the same menu ("after “Selection”", "2 of 2"), or nil.
    public var hint: String? { route.last?.hint }

    /// The line under the title: the path, and the hint when there is one.
    public var detailText: String {
        guard let hint else { return pathText }
        return pathText.isEmpty ? hint : pathText + " · " + hint
    }

    /// "File ▸ Export", the path as shown under the title.
    public var pathText: String { path.joined(separator: " ▸ ") }

    /// The whole route to the item, for messages: "File ▸ Export ▸ PDF…".
    public var fullPath: String { (path + [title]).joined(separator: " ▸ ") }

    /// Identity across snapshots of the same app: each step's title, plus shortcut and position for twins.
    public var key: [String] { route.map(\.keyPart) }
}

/// A live Accessibility element. It is only valid while the app that owns it keeps the item; it is never written to disk.
public final class ElementRef: @unchecked Sendable {
    public let element: AXUIElement
    public init(_ element: AXUIElement) { self.element = element }
}

/// Everything read from one app's menu bar at one moment.
public struct MenuSnapshot: Sendable {
    public let pid: pid_t
    public let appName: String
    public let commands: [MenuCommand]
    /// `elements[i]` is the live element for `commands[i]`.
    let elements: [ElementRef]
    public let readAt: Date
    /// How long the read took.
    public let duration: TimeInterval
    /// True when a limit (item count, depth or time) stopped the read before the whole tree was seen.
    public let isPartial: Bool

    public init(pid: pid_t, appName: String, commands: [MenuCommand], elements: [ElementRef], readAt: Date = Date(),
                duration: TimeInterval = 0, isPartial: Bool = false) {
        precondition(commands.count == elements.count, "every command needs its element")
        self.pid = pid
        self.appName = appName
        self.commands = commands
        self.elements = elements
        self.readAt = readAt
        self.duration = duration
        self.isPartial = isPartial
    }

    public func element(for command: MenuCommand) -> ElementRef? {
        guard command.id >= 0, command.id < elements.count, commands[command.id].key == command.key else { return nil }
        return elements[command.id]
    }
}
