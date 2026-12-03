import AppKit
import MenuTrekKit

/// What the palette shows and does.
///
/// Many apps (BBEdit, Xcode) decide which menu items are enabled, checked or even what they're called from the window
/// that has the keyboard. While the palette is open, the palette has the keyboard, so a read made then describes the
/// app with no document in front. So menus are read while the palette is closed (`refreshInBackground`, driven by
/// `MenuWatcher`), the palette opens on that read, and a command is checked against the live menu only after the
/// palette has closed and the app has its window back (D-0014).
@MainActor
final class PaletteModel: ObservableObject {
    enum State: Equatable {
        case loading
        case ready
        case needsPermission
        /// MenuTrek itself was in front.
        case ownApp
        case failed(String)
    }

    @Published var query = "" {
        didSet {
            guard query != oldValue else { return }
            problem = nil                       // a message about the last choice goes once the search changes
            refilter()
        }
    }
    @Published private(set) var results: [MenuCommand] = []
    @Published var selection = 0
    @Published private(set) var state: State = .loading
    /// False when the only read available was made while the palette was open: enabled and checked states are then
    /// unknown, so rows show neither, rather than wrong ones.
    @Published private(set) var statesKnown = true
    /// A problem with the last command chosen, shown under the list.
    @Published private(set) var problem: String? {
        didSet { if let problem, problem != oldValue { announce(text: problem) } }
    }
    @Published private(set) var targetName = ""
    @Published private(set) var targetIcon: NSImage?
    /// Bumped every time the palette opens, so the view puts the cursor back in the search field.
    @Published private(set) var openCount = 0

    /// Called to hide the palette; the controller sets it.
    var dismiss: () -> Void = {}

    /// One read of an app's menus, and whether it was made with the app's own window holding the keyboard.
    private struct Read {
        let snapshot: MenuSnapshot
        let statesKnown: Bool
    }

    private var snapshot: MenuSnapshot?
    /// The name usage history files this app's commands under: its bundle ID, or its name if it has none.
    private var usageApp = ""
    /// The last read of each running app, in memory only, dropped when the app quits.
    private var cache: [pid_t: Read] = [:]
    /// True while the palette is on screen. No background read starts then.
    private(set) var isOpen = false
    /// Bumped on every opening, so a background read that overlapped an opening can tell.
    private var openings = 0
    private var generation = 0
    private var readCancel: CancelFlag?
    private var backgroundCancel: CancelFlag?
    private let readQueue = DispatchQueue(label: "MenuTrek.read", qos: .userInitiated)
    private let runQueue = DispatchQueue(label: "MenuTrek.run", qos: .userInitiated)

    init() {
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification,
                                                          object: nil, queue: .main) { note in
            let pid = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.processIdentifier
            MainActor.assumeIsolated { if let pid { self.cache[pid] = nil } }
        }
    }

    private var showUnavailable: Bool { UserDefaults.standard.object(forKey: "showUnavailable") as? Bool ?? true }
    private var includeAppleMenu: Bool { UserDefaults.standard.bool(forKey: "includeAppleMenu") }
    private var ownPID: pid_t { ProcessInfo.processInfo.processIdentifier }

    private func options() -> ReadOptions {
        var o = ReadOptions(includeAppleMenu: includeAppleMenu)
        o.timeBudget = 4
        return o
    }

    // MARK: Reading while the palette is closed

    /// Reads `app`'s menus now, while its own window has the keyboard, so the next opening shows the truth.
    /// Does nothing while the palette is open.
    func refreshInBackground(_ app: NSRunningApplication) {
        guard !isOpen, AXIsProcessTrusted(), app.processIdentifier != ownPID, !app.isTerminated else { return }
        backgroundCancel?.cancel()
        let cancel = CancelFlag()
        backgroundCancel = cancel
        var o = options()
        o.cancel = cancel
        let pid = app.processIdentifier, name = app.localizedName ?? "app", started = openings
        readQueue.async {
            guard let snap = try? MenuReader.read(pid: pid, appName: name, options: o) else { return }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    // If the palette opened during the read, the end of it may describe the wrong window: keep it only
                    // when there is nothing better, and don't trust its states.
                    if self.openings == started {
                        self.cache[pid] = Read(snapshot: snap, statesKnown: true)
                    } else if self.cache[pid] == nil {
                        self.cache[pid] = Read(snapshot: snap, statesKnown: false)
                    }
                }
            }
        }
    }

    // MARK: Opening

    func open(target app: NSRunningApplication?) {
        isOpen = true
        openings += 1
        generation += 1
        backgroundCancel?.cancel()
        readCancel?.cancel()
        openCount += 1
        query = ""
        problem = nil
        selection = 0
        results = []
        snapshot = nil
        statesKnown = true
        targetName = app?.localizedName ?? "this app"
        usageApp = app?.bundleIdentifier ?? targetName
        targetIcon = app?.icon

        #if DEBUG
        // Debug builds only: `-demoMenus YES` shows a made-up editor's menus, for layout checks and screenshots.
        if UserDefaults.standard.bool(forKey: "demoMenus") {
            targetName = "Sample Editor"
            targetIcon = NSImage(systemSymbolName: "doc.text", accessibilityDescription: nil)
            snapshot = DemoMenus.snapshot
            state = .ready
            refilter()
            if let q = UserDefaults.standard.string(forKey: "demoQuery") { query = q }   // `-demoQuery text`
            return
        }
        #endif
        guard AXIsProcessTrusted() else { state = .needsPermission; return }
        guard let app, app.processIdentifier != ownPID else { state = .ownApp; return }

        if let cached = cache[app.processIdentifier] {
            show(cached)
            #if DEBUG
            if let q = UserDefaults.standard.string(forKey: "demoQuery") { query = q }   // also for real apps, in Debug
            #endif
        } else {
            // Nothing read yet (MenuTrek just started, or the app opened a moment ago). Read now; the palette already
            // has the keyboard, so this read's enabled and checked states can't be trusted.
            state = .loading
            readNow(app)
        }
    }

    func close() {
        isOpen = false
        generation += 1                 // a read still running for this opening is ignored when it ends
        readCancel?.cancel()
    }

    private func show(_ read: Read) {
        snapshot = read.snapshot
        statesKnown = read.statesKnown
        state = .ready
        refilter()
    }

    private func readNow(_ app: NSRunningApplication) {
        let gen = generation
        let pid = app.processIdentifier, name = targetName
        var o = options()
        let cancel = CancelFlag()
        o.cancel = cancel
        readCancel = cancel
        readQueue.async {
            let result = Result { try MenuReader.read(pid: pid, appName: name, options: o) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self.finishReadNow(result, pid: pid, generation: gen) }
            }
        }
    }

    private func finishReadNow(_ result: Result<MenuSnapshot, Error>, pid: pid_t, generation gen: Int) {
        switch result {
        case .success(let snap):
            let read = Read(snapshot: snap, statesKnown: false)
            if cache[pid] == nil { cache[pid] = read }
            guard gen == generation else { return }
            show(read)
        case .failure(let error):
            guard gen == generation else { return }
            switch error as? MenuReadError {
            case .notTrusted: state = .needsPermission
            case .appNotRunning: state = .failed("\(targetName) has quit.")
            case .notResponding: state = .failed("\(targetName) didn't answer in time. Try again when it's less busy.")
            case .cancelled: return
            case .noMenuBar, .none: state = .failed("\(targetName) doesn't share its menus with Accessibility, so MenuTrek can't list them.")
            }
        }
    }

    // MARK: Searching and moving

    private func refilter() {
        guard let snapshot else { results = []; return }
        let app = usageApp
        let usage = UsageStore.shared
        results = Matcher.rank(snapshot.commands, query: query, includeUnavailable: showUnavailable || !statesKnown,
                               boost: { usage.boost(app: app, command: $0) })
        selection = 0
    }

    func move(_ delta: Int) {
        guard !results.isEmpty else { return }
        selection = max(0, min(results.count - 1, selection + delta))
        announce(results[selection])
    }

    /// VoiceOver keeps focus in the search field, so the selected row is read out as it changes.
    private func announce(_ c: MenuCommand) {
        var text = c.title
        if !c.path.isEmpty { text += ", in \(c.pathText)" }
        if let hint = c.hint { text += ", \(hint)" }
        if statesKnown && !c.isEnabled { text += ", unavailable" }
        if statesKnown && c.isChecked { text += ", checked" }
        announce(text: text)
    }

    private func announce(text: String) {
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    // MARK: Running

    /// Closes the palette, gives the app a moment to take its window's keyboard focus back, then checks the command
    /// against the live menu and presses it once. A problem is reported by reopening the palette over the same app.
    func runSelected() {
        guard results.indices.contains(selection), let snapshot else { NSSound.beep(); return }
        let command = results[selection]
        let app = usageApp, pid = snapshot.pid
        dismiss()
        runQueue.asyncAfter(deadline: .now() + 0.15) {
            let outcome: Result<PressOutcome, RunProblem> = CommandRunner.prepare(command, in: snapshot).map { CommandRunner.press($0) }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    switch outcome {
                    case .success(.failed(let code)):
                        self.report(RunProblem.failed(title: command.title, code: code).message, pid: pid)
                    case .success:
                        // Ran (or almost certainly ran, for an app that didn't reply): count it.
                        UsageStore.shared.record(app: app, command: command)
                    case .failure(let problem):
                        self.report(problem.message, pid: pid)
                    }
                }
            }
        }
    }

    /// Beeps, and reopens the palette with the reason, but only over the same app; never over something else.
    private func report(_ message: String, pid: pid_t) {
        NSSound.beep()
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { return }
        AppController.shared.palette.showProblem(message)
    }

    /// Shows a message in a palette that has just been reopened.
    func show(problem message: String) {
        problem = message
    }

    #if DEBUG
    /// Debug builds only (`-runOnLaunch "Menu ▸ Item"`): runs that exact item through the same steps as Return.
    func debugRun(path: String) {
        let key = path.components(separatedBy: "▸").map { $0.trimmingCharacters(in: .whitespaces) }
        query = key.last ?? ""                                   // the list stops at 200 rows; narrow it first
        guard let i = results.firstIndex(where: { $0.key == key }) else {
            problem = "Debug: no item \(path) among \(results.count) results"
            return
        }
        selection = i
        runSelected()
    }
    #endif
}
