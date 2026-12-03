import ApplicationServices
import Foundation

public enum MenuReadError: Error, Equatable, Sendable {
    /// MenuTrek isn't allowed to use Accessibility (System Settings ▸ Privacy & Security ▸ Accessibility).
    case notTrusted
    /// The app quit before or while its menus were read.
    case appNotRunning
    /// The app didn't answer within the time limit.
    case notResponding
    /// The app has no menu bar Accessibility can see.
    case noMenuBar
    /// `ReadOptions.cancel` was set: nobody wants this read any more.
    case cancelled
}

/// A flag one thread sets and another checks, to stop a read nobody is waiting for.
public final class CancelFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    public init() {}
    public func cancel() { lock.withLock { cancelled = true } }
    public var isCancelled: Bool { lock.withLock { cancelled } }
}

public struct ReadOptions: Sendable {
    /// Include the Apple menu (About This Mac, Sleep, Restart…). Off by default.
    public var includeAppleMenu = false
    public var maxItems = 8000
    public var maxDepth = 12
    /// Stop reading after this long and keep what was read.
    public var timeBudget: TimeInterval = 4
    /// The longest any one request to the app may take.
    public var requestTimeout: Float = 1
    /// Checked before every request; once set, the read stops and throws `MenuReadError.cancelled`.
    public var cancel: CancelFlag?

    public init(includeAppleMenu: Bool = false) { self.includeAppleMenu = includeAppleMenu }
}

/// Reads an app's menu bar through the public Accessibility API. It only reads: it never opens a menu, presses an
/// item or sends a key. Call it off the main thread; a slow app can take up to `ReadOptions.timeBudget`.
public enum MenuReader {
    public static func read(pid: pid_t, appName: String, options: ReadOptions = ReadOptions()) throws -> MenuSnapshot {
        guard AXIsProcessTrusted() else { throw MenuReadError.notTrusted }
        guard isRunning(pid) else { throw MenuReadError.appNotRunning }
        if options.cancel?.isCancelled == true { throw MenuReadError.cancelled }
        AX.setGlobalTimeout(options.requestTimeout)

        let started = Date()
        let app = AXUIElementCreateApplication(pid)
        let (barValue, barError) = AX.copy(app, AX.menuBar)
        guard let bar = AX.element(barValue) else {
            switch barError {
            case .apiDisabled: throw MenuReadError.notTrusted
            case .cannotComplete: throw isRunning(pid) ? MenuReadError.notResponding : MenuReadError.appNotRunning
            case .invalidUIElement: throw MenuReadError.appNotRunning
            default: throw MenuReadError.noMenuBar
            }
        }

        var walk = Walk(options: options, started: started)
        // Twin information for top-level menus is worked out over every titled menu bar item, the Apple menu
        // included, exactly as CommandRunner.resolve counts them when finding an item again.
        var tops: [(title: String, menu: AXUIElement?, index: Int)] = []
        for (index, top) in AX.elements(AX.copy(bar, AX.children).0).enumerated() {
            let (vals, _) = AX.copyMany(top, [AX.role, AX.title, AX.description, AX.children])
            let role = AX.string(vals[0])
            guard role == AX.menuBarItemRole || role == AX.menuItemRole else { continue }
            let title = MenuReader.itemTitle(vals[1], vals[2])
            guard !title.isEmpty else { continue }
            tops.append((title, AX.submenu(of: AX.elements(vals[3])), index))
        }
        let topSteps = Twins.steps(for: tops.map { ($0.title, "") })
        for (top, step) in zip(tops, topSteps) {
            guard !walk.stopped, !walk.cancelled else { break }
            if top.index == 0 && !options.includeAppleMenu { continue }    // the Apple menu always comes first
            guard let menu = top.menu else { continue }
            walk.menu(menu, route: [step], depth: 1)
        }
        if walk.cancelled { throw MenuReadError.cancelled }
        return MenuSnapshot(pid: pid, appName: appName, commands: walk.commands, elements: walk.elements,
                            readAt: started, duration: Date().timeIntervalSince(started), isPartial: walk.stopped)
    }

    static func isRunning(_ pid: pid_t) -> Bool {
        pid > 0 && (kill(pid, 0) == 0 || errno == EPERM)
    }

    /// The state of one read: what has been found and whether a limit has stopped it.
    struct Walk {
        let options: ReadOptions
        let started: Date
        var commands: [MenuCommand] = []
        var elements: [ElementRef] = []
        var stopped = false
        var cancelled = false

        mutating func menu(_ list: AXUIElement, route: [Step], depth: Int) {
            guard depth <= options.maxDepth else { stopped = true; return }
            // First every item's attributes, so twins can be told apart; then the submenus and commands.
            var rows: [(item: AXUIElement, values: [CFTypeRef?], title: String, shortcut: String)] = []
            for item in AX.elements(AX.copy(list, AX.children).0) {
                if options.cancel?.isCancelled == true {
                    cancelled = true
                    return
                }
                if Date().timeIntervalSince(started) > options.timeBudget {
                    // Out of time partway through this menu: list none of it, rather than mark twins as unique.
                    stopped = true
                    return
                }
                let (v, _) = AX.copyMany(item, AX.itemAttributes)
                guard AX.string(v[0]) == AX.menuItemRole else { continue }
                let title = itemTitle(v[1], v[2])
                guard !title.isEmpty else { continue }                       // separators and blank rows
                let shortcut = ShortcutText.display(char: AX.string(v[4]), glyph: AX.int(v[5]), modifiers: AX.int(v[6]) ?? 0)
                rows.append((item, v, title, shortcut))
            }
            let steps = Twins.steps(for: rows.map { ($0.title, $0.shortcut) })
            for (row, step) in zip(rows, steps) {
                if commands.count >= options.maxItems {
                    stopped = true
                    return
                }
                if let sub = AX.submenu(of: AX.elements(row.values[8])) {
                    menu(sub, route: route + [step], depth: depth + 1)
                    if stopped || cancelled { return }
                    continue
                }
                let mark = AX.string(row.values[7]) ?? ""
                commands.append(MenuCommand(id: commands.count, route: route + [step],
                                            isEnabled: AX.bool(row.values[3]) ?? true, isChecked: !mark.isEmpty))
                elements.append(ElementRef(row.item))
            }
        }
    }

    /// An item's title: AXTitle, or AXDescription for an untitled item, trimmed.
    static func itemTitle(_ title: CFTypeRef?, _ description: CFTypeRef?) -> String {
        (AX.string(title).flatMap { $0.isEmpty ? nil : $0 } ?? AX.string(description) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
