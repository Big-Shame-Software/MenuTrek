import BSSFeedback
import SwiftUI

/// MenuTrek lives in the menu bar (LSUIElement): no Dock icon and no main window. The palette is a floating panel
/// opened by the shortcut or from the menu bar item.
@main
struct MenuTrekApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @ObservedObject private var controller = AppController.shared

    static let repository = "Big-Shame-Software/MenuTrek"

    var body: some Scene {
        MenuBarExtra("MenuTrek", systemImage: "filemenu.and.selection") {
            StatusMenu(controller: controller)
        }
        Settings {
            SettingsView(controller: controller)
        }
        .commands { FeedbackCommands(repository: Self.repository) }
    }
}

/// The menu bar item's menu.
struct StatusMenu: View {
    @ObservedObject var controller: AppController
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Open Command Palette (\(controller.shortcut.display))") {
            controller.palette.show()
        }
        if !controller.trusted {
            Button("Allow Accessibility Access…") { controller.openAccessibilitySettings() }
        }
        if let problem = controller.shortcutProblem {
            Text(problem)
        }
        Divider()
        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        Button("About MenuTrek") { AboutWindow.show() }
        Button("MenuTrek Help") { HelpWindow.show() }
        Button("Report an Issue…") {
            if let url = IssueLink(repository: MenuTrekApp.repository)?.url(app: .current(), macOS: AppInfo.macOSVersion()) {
                NSWorkspace.shared.open(url)
            }
        }
        Divider()
        Button("Quit MenuTrek") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
