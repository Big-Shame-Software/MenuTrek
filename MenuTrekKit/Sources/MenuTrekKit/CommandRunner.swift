import ApplicationServices
import Foundation

/// Why a command could not be run. Each case has a plain message for the palette.
public enum RunProblem: Error, Equatable, Sendable {
    case notTrusted
    case appGone(app: String)
    case unavailable(title: String)
    case missing(path: String)
    case ambiguous(path: String)
    case failed(title: String, code: Int32)

    public var message: String {
        switch self {
        case .notTrusted: return "MenuTrek isn't allowed to use Accessibility."
        case .appGone(let app): return "\(app) has quit."
        case .unavailable(let title): return "“\(title)” isn't available right now."
        case .missing(let path): return "“\(path)” is no longer in the menu."
        case .ambiguous(let path): return "More than one menu item is called “\(path)”, so MenuTrek didn't guess."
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

        if let ref = snapshot.element(for: command), let (title, enabled) = titleAndEnabled(ref.element), title == command.title {
            return enabled ? .success(ref) : .failure(.unavailable(title: command.title))
        }
        // The element is gone or now says something else: find the item again by its path.
        switch resolve(command.key, pid: snapshot.pid, appName: snapshot.appName) {
        case .failure(let p):
            return .failure(p)
        case .success(let el):
            guard let (_, enabled) = titleAndEnabled(el) else { return .failure(.missing(path: command.fullPath)) }
            return enabled ? .success(ElementRef(el)) : .failure(.unavailable(title: command.title))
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

    /// Walks the menu bar by exact titles. Every step must match exactly one item.
    static func resolve(_ key: [String], pid: pid_t, appName: String) -> Result<AXUIElement, RunProblem> {
        let full = key.joined(separator: " ▸ ")
        let app = AXUIElementCreateApplication(pid)
        guard let bar = AX.element(AX.copy(app, AX.menuBar).0) else {
            return .failure(MenuReader.isRunning(pid) ? .missing(path: full) : .appGone(app: appName))
        }
        return find(key, in: AX.elements(AX.copy(bar, AX.children).0),
                    title: { titleAndEnabled($0)?.0 },
                    children: { item in
                        guard let sub = AX.submenu(of: AX.elements(AX.copy(item, AX.children).0)) else { return nil }
                        return AX.elements(AX.copy(sub, AX.children).0)
                    })
    }

    /// The one item at `key` in a menu tree, or why there isn't exactly one. Never a closest match: each step needs
    /// exactly one item whose title equals that step. `children` is nil for an item with no submenu.
    static func find<Node>(_ key: [String], in top: [Node], title: (Node) -> String?,
                           children: (Node) -> [Node]?) -> Result<Node, RunProblem> {
        let full = key.joined(separator: " ▸ ")
        var level = top
        for (depth, name) in key.enumerated() {
            let matches = level.filter { title($0) == name }
            guard matches.count == 1 else {
                return .failure(matches.isEmpty ? .missing(path: full) : .ambiguous(path: full))
            }
            if depth == key.count - 1 { return .success(matches[0]) }
            guard let next = children(matches[0]) else { return .failure(.missing(path: full)) }
            level = next
        }
        return .failure(.missing(path: full))
    }
}
