import AppKit
import MenuTrekKit

// menutrek-probe: prints one running app's menu commands the way MenuTrek reads them.
//
//   menutrek-probe <bundle id | app name | pid> [--apple] [--query <text>] [--press "<Menu ▸ Item>"]
//
// It only reads, unless --press is given; then it presses that one item once, after the same checks MenuTrek makes.
// Menu titles can include document names and recent files: look before pasting the output anywhere.

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

var args = Array(CommandLine.arguments.dropFirst())
guard let target = args.first, !target.hasPrefix("--") else {
    fail("usage: menutrek-probe <bundle id | app name | pid> [--apple] [--query <text>] [--press \"<Menu ▸ Item>\"]")
}
args.removeFirst()
var options = ReadOptions()
var query: String?
var press: String?
while let a = args.first {
    args.removeFirst()
    switch a {
    case "--apple": options.includeAppleMenu = true
    case "--query": query = args.isEmpty ? nil : args.removeFirst()
    case "--press": press = args.isEmpty ? nil : args.removeFirst()
    default: fail("unknown option \(a)")
    }
}

let running = NSWorkspace.shared.runningApplications
let app = pid_t(target).flatMap { NSRunningApplication(processIdentifier: $0) }
    ?? running.first { $0.bundleIdentifier == target }
    ?? running.first { $0.localizedName?.caseInsensitiveCompare(target) == .orderedSame }
guard let app else { fail("no running app matches \(target)") }
let name = app.localizedName ?? target

let snapshot: MenuSnapshot
do {
    snapshot = try MenuReader.read(pid: app.processIdentifier, appName: name, options: options)
} catch {
    fail("could not read \(name): \(error)")
}

print("# \(name) \(app.bundleIdentifier ?? "") pid \(app.processIdentifier)")
let version = app.bundleURL.flatMap { Bundle(url: $0) }?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
print("# version \(version ?? "?"), \(snapshot.commands.count) commands in \(Int(snapshot.duration * 1000)) ms\(snapshot.isPartial ? ", PARTIAL" : "")")

let list = query.map { Matcher.rank(snapshot.commands, query: $0, limit: 30) } ?? snapshot.commands
for c in list {
    let flags = (c.isEnabled ? " " : "x") + (c.isChecked ? "✓" : " ")
    print("\(flags) \(c.fullPath)\(c.shortcut.isEmpty ? "" : "   \(c.shortcut)")")
}

if let press {
    let wanted = press.components(separatedBy: "▸").map { $0.trimmingCharacters(in: .whitespaces) }
    let matches = snapshot.commands.filter { $0.key == wanted }
    guard matches.count == 1 else { fail("--press: \(matches.count) items match \(press)") }
    switch CommandRunner.prepare(matches[0], in: snapshot) {
    case .failure(let p): fail("--press: \(p.message)")
    case .success(let ref):
        print("# press \(press): \(CommandRunner.press(ref))")
    }
}
