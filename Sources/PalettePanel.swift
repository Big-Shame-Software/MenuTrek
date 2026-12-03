import AppKit
import SwiftUI

/// A floating panel that takes the keyboard without making MenuTrek the active app. The app in front stays in front,
/// with its window, selection and menu bar untouched, so a command runs exactly where it would from its own menu.
final class PalettePanel: NSPanel {
    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 640, height: 420),
                   styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView],
                   backing: .buffered, defer: true)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        for b in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] { standardWindowButton(b)?.isHidden = true }
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        animationBehavior = .utilityWindow
        title = "MenuTrek"
    }

    override var canBecomeKey: Bool { true }

    /// Escape closes the palette wherever the keyboard focus is inside it.
    override func cancelOperation(_ sender: Any?) {
        (delegate as? PaletteController)?.dismiss()
    }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PaletteController: NSObject, NSWindowDelegate {
    let model = PaletteModel()
    /// Called after the palette closes (MenuWatcher reads the app again once it has its window back).
    var onClose: () -> Void = {}
    private lazy var panel: PalettePanel = {
        let p = PalettePanel()
        p.contentView = NSHostingView(rootView: PaletteView(model: model))
        p.delegate = self
        return p
    }()

    override init() {
        super.init()
        model.dismiss = { [weak self] in self?.dismiss() }
    }

    var isShown: Bool { panel.isVisible }

    func toggle() {
        if panel.isVisible { dismiss() } else { show() }
    }

    func show() {
        model.open(target: NSWorkspace.shared.frontmostApplication)
        position()
        panel.makeKeyAndOrderFront(nil)
    }

    /// Reopens the palette for the same app to report a problem that came after it closed.
    func showProblem(_ message: String) {
        show()
        model.show(problem: message)
    }

    func dismiss() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        model.close()
        onClose()
    }

    /// Centered on the screen with the pointer, a little above the middle, like a search field.
    private func position() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else { return }
        let area = screen.visibleFrame
        let size = panel.frame.size
        let x = area.midX - size.width / 2
        let y = area.maxY - area.height * 0.18 - size.height
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: max(area.minY, y).rounded()))
    }

    // Clicking anywhere else closes it, as a menu would.
    func windowDidResignKey(_ notification: Notification) {
        dismiss()
    }
}
