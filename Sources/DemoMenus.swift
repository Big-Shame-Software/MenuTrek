#if DEBUG
import ApplicationServices
import MenuTrekKit

/// Debug builds only: a made-up text editor's menus, shown with `-demoMenus YES`. Nothing here can be run: every
/// element points at no app, so choosing one reports that it is no longer in the menu.
enum DemoMenus {
    static let snapshot: MenuSnapshot = {
        let rows: [([String], String, String, Bool, Bool)] = [
            (["File"], "New Document", "⌘N", true, false),
            (["File"], "Open…", "⌘O", true, false),
            (["File", "Open Recent"], "Clear Menu", "", true, false),
            (["File"], "Save", "⌘S", true, false),
            (["File"], "Save As…", "⇧⌘S", true, false),
            (["File", "Export"], "PDF…", "", true, false),
            (["File", "Export"], "HTML…", "", false, false),
            (["File"], "Print…", "⌘P", true, false),
            (["Edit"], "Undo Typing", "⌘Z", true, false),
            (["Edit"], "Select All", "⌘A", true, false),
            (["Edit", "Find"], "Find…", "⌘F", true, false),
            (["Edit", "Find"], "Find Next", "⌘G", true, false),
            (["Edit", "Find"], "Use Selection for Find", "⌘E", false, false),
            (["Text"], "Change Case…", "", true, false),
            (["Text"], "Hard Wrap…", "", true, false),
            (["Text"], "Zap Gremlins…", "", true, false),
            (["Text"], "Sort Lines…", "", true, false),
            (["View"], "Show Line Numbers", "", true, true),
            (["View"], "Show Invisibles", "⌥⌘I", true, false),
            (["View"], "Soft Wrap Text", "", true, true),
            (["View", "Text Size"], "Bigger", "⌘+", true, false),
            (["View", "Text Size"], "Smaller", "⌘−", true, false),
            (["Window"], "Minimize", "⌘M", true, false),
            (["Window"], "Bring All to Front", "", true, false),
        ]
        let nowhere = ElementRef(AXUIElementCreateApplication(0))
        let commands = rows.enumerated().map { i, r in
            MenuCommand(id: i, title: r.1, path: r.0, shortcut: r.2, isEnabled: r.3, isChecked: r.4)
        }
        return MenuSnapshot(pid: 0, appName: "Sample Editor", commands: commands, elements: commands.map { _ in nowhere })
    }()
}
#endif
