import AppKit
import ApplicationServices

/// Keeps the palette's read of the front app current while the palette is closed (D-0014).
///
/// It reads the front app's menus when that app comes to the front, when its focused window or focused control
/// changes (after a short quiet spell, so a burst of changes costs one read), and just after the palette closes.
/// It never reads while the palette is open, and never touches background apps.
@MainActor
final class MenuWatcher {
    private let model: PaletteModel
    private var observer: AXObserver?
    private var watchedPID: pid_t = 0
    private var timer: Timer?
    private var activation: NSObjectProtocol?

    /// The quiet spell after a focus change before reading.
    static let settle: TimeInterval = 0.6

    init(model: PaletteModel) {
        self.model = model
    }

    func start() {
        activation = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.frontChanged(to: app) }
        }
        frontChanged(to: NSWorkspace.shared.frontmostApplication)
    }

    /// Called when the palette closes: the app has its window back, so read it again shortly.
    func paletteClosed() {
        schedule(after: 0.3)
    }

    /// Called when Accessibility permission arrives, since observers can't be made without it.
    func permissionChanged() {
        watchedPID = 0
        frontChanged(to: NSWorkspace.shared.frontmostApplication)
    }

    private func frontChanged(to app: NSRunningApplication?) {
        guard let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        if app.processIdentifier != watchedPID { watch(app.processIdentifier) }
        schedule(after: 0.2)
    }

    private func schedule(after delay: TimeInterval) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let app = NSWorkspace.shared.frontmostApplication,
                      app.processIdentifier == self.watchedPID else { return }
                self.model.refreshInBackground(app)
            }
        }
    }

    // MARK: Accessibility notifications from the front app

    private func watch(_ pid: pid_t) {
        stopWatching()
        watchedPID = pid
        guard AXIsProcessTrusted() else { return }
        var created: AXObserver?
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            let watcher = Unmanaged<MenuWatcher>.fromOpaque(refcon).takeUnretainedValue()
            MainActor.assumeIsolated { watcher.schedule(after: MenuWatcher.settle) }
        }
        guard AXObserverCreate(pid, callback, &created) == .success, let created else { return }
        let app = AXUIElementCreateApplication(pid)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for name in [kAXFocusedWindowChangedNotification, kAXFocusedUIElementChangedNotification, kAXMainWindowChangedNotification] {
            AXObserverAddNotification(created, app, name as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .defaultMode)
        observer = created
    }

    private func stopWatching() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        }
        observer = nil
    }
}
