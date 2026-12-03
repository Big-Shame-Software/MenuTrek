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
        let tops = AX.elements(AX.copy(bar, AX.children).0)
        for (index, top) in tops.enumerated() {
            if index == 0 && !options.includeAppleMenu { continue }        // the Apple menu always comes first
            guard !walk.stopped, !walk.cancelled else { break }
            let (vals, _) = AX.copyMany(top, [AX.title, AX.children])
            guard let title = AX.string(vals[0]), !title.isEmpty,
                  let menu = AX.submenu(of: AX.elements(vals[1])) else { continue }
            walk.menu(menu, path: [title], depth: 1)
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

        mutating func menu(_ list: AXUIElement, path: [String], depth: Int) {
            guard depth <= options.maxDepth else { stopped = true; return }
            for item in AX.elements(AX.copy(list, AX.children).0) {
                if options.cancel?.isCancelled == true {
                    cancelled = true
                    return
                }
                if commands.count >= options.maxItems || Date().timeIntervalSince(started) > options.timeBudget {
                    stopped = true
                    return
                }
                let (v, _) = AX.copyMany(item, AX.itemAttributes)
                guard AX.string(v[0]) == AX.menuItemRole else { continue }
                let title = (AX.string(v[1]).flatMap { $0.isEmpty ? nil : $0 } ?? AX.string(v[2]) ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { continue }                       // separators and blank rows
                if let sub = AX.submenu(of: AX.elements(v[8])) {
                    menu(sub, path: path + [title], depth: depth + 1)
                    if stopped || cancelled { return }
                    continue
                }
                let shortcut = ShortcutText.display(char: AX.string(v[4]), glyph: AX.int(v[5]), modifiers: AX.int(v[6]) ?? 0)
                let mark = AX.string(v[7]) ?? ""
                commands.append(MenuCommand(id: commands.count, title: title, path: path, shortcut: shortcut,
                                            isEnabled: AX.bool(v[3]) ?? true, isChecked: !mark.isEmpty))
                elements.append(ElementRef(item))
            }
        }
    }
}
