import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement

/// App-wide state: the shortcut, Accessibility permission, and the palette.
@MainActor
final class AppController: ObservableObject {
    static let shared = AppController()

    @Published private(set) var trusted = AXIsProcessTrusted()
    @Published private(set) var shortcut = Shortcut.load()
    /// Set when the shortcut couldn't be registered (usually because another app holds it).
    @Published private(set) var shortcutProblem: String?

    let palette = PaletteController()
    private lazy var watcher = MenuWatcher(model: palette.model)
    private var trustTimer: Timer?

    func start() {
        HotKey.shared.onPress = { [weak self] in self?.palette.toggle() }
        palette.onClose = { [weak self] in self?.watcher.paletteClosed() }
        watcher.start()
        registerShortcut()
        if !trusted {
            // Shows the system's own prompt once, pointing at System Settings ▸ Privacy & Security ▸ Accessibility.
            let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        }
        watchTrust()
        #if DEBUG
        // Debug builds only: `-openPaletteOnLaunch YES` / `-openAboutOnLaunch YES` show those at once, for layout checks.
        if UserDefaults.standard.bool(forKey: "openPaletteOnLaunch") { palette.show() }
        if UserDefaults.standard.bool(forKey: "openAboutOnLaunch") { AboutWindow.show() }
        // `-runOnLaunch "Menu ▸ Item"`: after the first background read, open the palette and run that item with Return's steps.
        if let path = UserDefaults.standard.string(forKey: "runOnLaunch") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                self.palette.show()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.palette.model.debugRun(path: path) }
            }
        }
        #endif
    }

    // MARK: Shortcut

    /// Registers `s` and keeps it only if that works. Otherwise the previous shortcut is registered again, stays
    /// saved, and `shortcutProblem` says why.
    func setShortcut(_ s: Shortcut) {
        let status = HotKey.shared.register(s)
        if status == noErr {
            shortcut = s
            s.save()
            shortcutProblem = nil
        } else {
            registerShortcut()
            shortcutProblem = (status == OSStatus(eventHotKeyExistsErr)
                ? "Another app already uses \(s.display)."
                : "\(s.display) couldn't be set up (error \(status)).") + " MenuTrek kept \(shortcut.display)."
        }
    }

    /// Unregisters while the recorder is listening, so pressing the current shortcut records it instead of opening the palette.
    func pauseShortcut() { HotKey.shared.unregister() }

    func registerShortcut() {
        let status = HotKey.shared.register(shortcut)
        shortcutProblem = status == noErr ? nil
            : status == OSStatus(eventHotKeyExistsErr) ? "Another app already uses \(shortcut.display). Choose another shortcut."
            : "\(shortcut.display) couldn't be set up (error \(status))."
    }

    // MARK: Accessibility

    /// Polls every two seconds, so the menu and Settings notice when permission is granted or taken away.
    private func watchTrust() {
        trustTimer?.invalidate()
        trustTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            MainActor.assumeIsolated {
                let now = AXIsProcessTrusted()
                if now != AppController.shared.trusted {
                    AppController.shared.trusted = now
                    AppController.shared.watcher.permissionChanged()
                }
            }
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Open at login

    var opensAtLogin: Bool { SMAppService.mainApp.status == .enabled }

    /// Returns an error message, or nil when the change worked.
    func setOpensAtLogin(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            objectWillChange.send()
            return nil
        } catch {
            objectWillChange.send()
            return "macOS didn't accept the change: \(error.localizedDescription)"
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { AppController.shared.start() }
    }
}
