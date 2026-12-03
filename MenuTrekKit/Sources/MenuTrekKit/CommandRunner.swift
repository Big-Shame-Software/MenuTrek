import ApplicationServices
import Foundation

/// Why a command could not be run. Each case has a plain message for the palette.
public enum RunProblem: Error, Equatable, Sendable {
    case notTrusted
    case appGone(app: String)
    case unavailable(title: String)
    case missing(path: String)
    /// The menu around a same-named item changed since it was read, so MenuTrek can't be sure which one was meant.
    case changed(path: String)
    case failed(title: String, code: Int32)

    public var message: String {
        switch self {
        case .notTrusted: return "MenuTrek isn't allowed to use Accessibility."
        case .appGone(let app): return "\(app) has quit."
        case .unavailable(let title): return "“\(title)” isn't available right now."
        case .missing(let path): return "“\(path)” is no longer in the menu."
        case .changed(let path): return "The items called “\(path)” changed since MenuTrek read the menu, so it didn't guess. Open the palette and try again."
        case .failed(let title, let code): return "“\(title)” didn't run (Accessibility error \(code))."
        }
    }
}

public enum PressOutcome: Equatable, Sendable {
    /// The app accepted the press.
    case done
    /// The app didn't reply in time. It usually still ran the command (a dialog it opened is holding its reply),
    /// so MenuTrek never presses again.
    case noReply
    case failed(Int32)
}

/// Checks a chosen command against the app's live menus and presses it.
///
/// A command is never run from a stale copy: `prepare` re-reads the item's title and enabled state, and when the item
/// has gone it looks the path up again and accepts only an exact, single match. It never falls back to the closest title.
public enum CommandRunner {
    public static func prepare(_ command: MenuCommand, in snapshot: MenuSnapshot) -> Result<ElementRef, RunProblem> {
        guard AXIsProcessTrusted() else { return .failure(.notTrusted) }
        guard MenuReader.isRunning(snapshot.pid) else { return .failure(.appGone(app: snapshot.appName)) }

        // An item with no same-named sibling anywhere on its route can be checked through the element read: its title
        // is enough. A twin is always looked up again, because a title alone can't tell twins apart.
        let isTwin = command.route.contains { $0.sameTitle > 1 }
        if !isTwin, let ref = snapshot.element(for: command), let (title, enabled) = titleAndEnabled(ref.element),
           title == command.title {
            return enabled ? .success(ref) : .failure(.unavailable(title: command.title))
        }
        // Identical twins are told apart by position only while the read is recent (D-0016).
        let fresh = Date().timeIntervalSince(snapshot.readAt) < positionLifetime
        switch resolve(command.route, pid: snapshot.pid, appName: snapshot.appName, allowPosition: fresh) {
        case .failure(let p):
            return .failure(p)
        case .success(let (el, _)):
            guard let (_, enabled) = titleAndEnabled(el) else { return .failure(.missing(path: command.fullPath)) }
            return enabled ? .success(ElementRef(el)) : .failure(.unavailable(title: command.title))
        }
    }

    /// How long after a read identical twins may still be told apart by their position.
    static let positionLifetime: TimeInterval = 120

    /// Looks the command up again by its route, ignoring the element remembered from the read, and says whether that
    /// lands at the position the item had when read. (Element identity can't be compared: some apps, Safari among
    /// them, hand out a new element object on every request.) Reads only; presses nothing. For menutrek-probe.
    public static func refind(_ command: MenuCommand, in snapshot: MenuSnapshot) -> Result<Bool, RunProblem> {
        resolve(command.route, pid: snapshot.pid, appName: snapshot.appName).map { found in
            found.index == command.route[command.route.count - 1].position
        }
    }

    /// Presses the item once. Never retried, whatever the result.
    public static func press(_ ref: ElementRef) -> PressOutcome {
        switch AXUIElementPerformAction(ref.element, kAXPressAction as CFString) {
        case .success: return .done
        case .cannotComplete: return .noReply
        case let err: return .failed(err.rawValue)
        }
    }

    static func titleAndEnabled(_ el: AXUIElement) -> (String, Bool)? {
        let (v, err) = AX.copyMany(el, [AX.title, AX.description, AX.enabled])
        guard err == .success else { return nil }
        let title = (AX.string(v[0]).flatMap { $0.isEmpty ? nil : $0 } ?? AX.string(v[1]) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (title, AX.bool(v[2]) ?? true)
    }

    /// Walks the menu bar by exact titles, telling twins apart as `find` describes.
    static func resolve(_ route: [Step], pid: pid_t, appName: String,
                        allowPosition: Bool = true) -> Result<(element: AXUIElement, index: Int), RunProblem> {
        let full = route.map(\.title).joined(separator: " ▸ ")
        let app = AXUIElementCreateApplication(pid)
        guard let bar = AX.element(AX.copy(app, AX.menuBar).0) else {
            return .failure(MenuReader.isRunning(pid) ? .missing(path: full) : .appGone(app: appName))
        }
        return find(route, in: AX.elements(AX.copy(bar, AX.children).0), allowPosition: allowPosition,
                    title: { el in
                        // Count the same children reading counts: menu items (and menu bar items) with a title.
                        let (v, _) = AX.copyMany(el, [AX.role, AX.title, AX.description])
                        let role = AX.string(v[0])
                        guard role == AX.menuItemRole || role == AX.menuBarItemRole else { return nil }
                        return MenuReader.itemTitle(v[1], v[2])
                    },
                    shortcut: { el in
                        let (v, _) = AX.copyMany(el, [AX.cmdChar, AX.cmdGlyph, AX.cmdModifiers])
                        return ShortcutText.display(char: AX.string(v[0]), glyph: AX.int(v[1]), modifiers: AX.int(v[2]) ?? 0)
                    },
                    children: { item in
                        guard let sub = AX.submenu(of: AX.elements(AX.copy(item, AX.children).0)) else { return nil }
                        return AX.elements(AX.copy(sub, AX.children).0)
                    }).map { (element: $0.node, index: $0.index) }
    }

    /// The one item at the end of `route` in a menu tree, or why there isn't exactly one. Never a closest match.
    ///
    /// At each step the same-named siblings must look as they did when read: as many items with that title, and as
    /// many with that title and shortcut. Then a title shared by no sibling is enough; among twins the shortcut decides
    /// when it is unique; identical twins are chosen by position, and only when `allowPosition` is set and the chosen
    /// one has the same anchor as when read. Anything else is `.changed` (refused). `children` is nil for an item with
    /// no submenu; untitled items (separators) are skipped, as when the menu was read.
    static func find<Node>(_ route: [Step], in top: [Node], allowPosition: Bool = true, title: (Node) -> String?,
                           shortcut: (Node) -> String, children: (Node) -> [Node]?) -> Result<(node: Node, index: Int), RunProblem> {
        let full = route.map(\.title).joined(separator: " ▸ ")
        var level = top
        for (depth, step) in route.enumerated() {
            let named: [(node: Node, title: String)] = level.compactMap { node in
                guard let t = title(node), !t.isEmpty else { return nil }
                return (node, t)
            }
            let sameTitle = named.indices.filter { named[$0].title == step.title }
            if sameTitle.isEmpty { return .failure(.missing(path: full)) }
            // A twin that is now alone, or a lone item that now has a twin: the menu changed around it.
            guard sameTitle.count == step.sameTitle else { return .failure(.changed(path: full)) }
            let index: Int
            if sameTitle.count == 1 {
                index = sameTitle[0]
            } else {
                let steps = Twins.steps(for: named.map { ($0.title, shortcut($0.node)) })
                let twins = sameTitle.filter { steps[$0].shortcut == step.shortcut }
                guard twins.count == step.twins, !twins.isEmpty else { return .failure(.changed(path: full)) }
                if twins.count == 1 {
                    index = twins[0]
                } else {
                    guard allowPosition, step.ordinal < twins.count, steps[twins[step.ordinal]].anchor == step.anchor else {
                        return .failure(.changed(path: full))
                    }
                    index = twins[step.ordinal]
                }
            }
            let pick = named[index].node
            if depth == route.count - 1 { return .success((pick, index)) }
            guard let next = children(pick) else { return .failure(.missing(path: full)) }
            level = next
        }
        return .failure(.missing(path: full))
    }
}
