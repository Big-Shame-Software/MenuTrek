import Foundation
import MenuTrekKit

/// Keeps `UsageHistory` in `~/Library/Application Support/MenuTrek/usage.json` (format menutrek-usage/1), readable
/// only by the user. It holds hashes, counts and dates: no menu titles (see UsageHistory).
@MainActor
final class UsageStore {
    static let shared = UsageStore()
    static let rememberKey = "rememberCommands"

    private(set) var history: UsageHistory
    private let url: URL?

    init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appending(path: "MenuTrek", directoryHint: .isDirectory)
        url = folder?.appending(path: "usage.json")
        if let url, let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode(UsageHistory.self, from: data), saved.format == UsageHistory.format {
            history = saved
        } else {
            history = UsageHistory()          // missing, unreadable or a future format: start fresh, don't overwrite yet
        }
    }

    /// On unless turned off in Settings.
    var isOn: Bool { UserDefaults.standard.object(forKey: Self.rememberKey) as? Bool ?? true }

    func boost(app: String, command: MenuCommand) -> Double {
        isOn ? history.boost(app: app, command: command) : 0
    }

    func record(app: String, command: MenuCommand) {
        guard isOn else { return }
        history.record(app: app, command: command)
        save()
    }

    func clear() {
        history.clear()
        save()
    }

    private func save() {
        guard let url, let data = try? JSONEncoder().encode(history) else { return }
        let fm = FileManager.default
        try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if (try? data.write(to: url, options: .atomic)) != nil {
            try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        }
    }
}
