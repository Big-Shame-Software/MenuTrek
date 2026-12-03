import CryptoKit
import Foundation

/// Which commands have been run, how often and how recently, so the palette can put them first.
///
/// Commands are remembered by a salted SHA-256 of app, menu path and title, never by their text: menu titles can hold
/// document names, recent files and browser history, and this is written to disk. The salt is random per Mac and
/// kept in the same file, so the hashes can't be matched against a list of common titles from another Mac.
public struct UsageHistory: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var count: Int
        public var lastUsed: Date
    }

    public static let format = "menutrek-usage/1"
    public var format = UsageHistory.format
    /// Hex, 32 random bytes.
    public private(set) var salt: String
    public private(set) var entries: [String: Entry] = [:]

    /// The most entries kept; the least useful are dropped past this.
    public static let limit = 2000

    public init(salt: String = UsageHistory.newSalt()) {
        self.salt = salt
    }

    public static func newSalt() -> String {
        var g = SystemRandomNumberGenerator()
        return (0..<32).map { _ in String(format: "%02x", UInt8.random(in: 0...255, using: &g)) }.joined()
    }

    /// The remembered identity of a command in an app: never its text.
    public func key(app: String, command: MenuCommand) -> String {
        // Unit separators keep ["a b"] and ["a", "b"] apart.
        let text = ([salt, app] + command.key).joined(separator: "\u{1F}")
        return SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    public mutating func record(app: String, command: MenuCommand, at now: Date = Date()) {
        let k = key(app: app, command: command)
        var e = entries[k] ?? Entry(count: 0, lastUsed: now)
        e.count += 1
        e.lastUsed = now
        entries[k] = e
        if entries.count > Self.limit { prune(now: now) }
    }

    public mutating func clear() {
        entries = [:]
    }

    /// How much to raise a command in the ranking: grows with use (slowly, so a few hundred uses don't swamp the
    /// match) and with recency (a run today counts more than one last month). 0 for a command never run.
    public func boost(app: String, command: MenuCommand, now: Date = Date()) -> Double {
        guard let e = entries[key(app: app, command: command)] else { return 0 }
        return Self.boost(e, now: now)
    }

    static let countWeight = 3.0
    static let recencyWeight = 6.0
    static let halfLifeDays = 7.0

    static func boost(_ e: Entry, now: Date) -> Double {
        let days = max(0, now.timeIntervalSince(e.lastUsed) / 86_400)
        return countWeight * log2(1 + Double(e.count)) + recencyWeight * pow(0.5, days / halfLifeDays)
    }

    /// Keeps the most useful entries, down to 90% of the limit, so pruning doesn't run on every record.
    mutating func prune(now: Date) {
        let keep = Self.limit * 9 / 10
        let ranked = entries.sorted { Self.boost($0.value, now: now) > Self.boost($1.value, now: now) }
        entries = Dictionary(uniqueKeysWithValues: ranked.prefix(keep).map { ($0.key, $0.value) })
    }
}

extension Matcher {
    /// Ranks with usage taken into account. With an empty query, commands that have been run come first (most useful
    /// first), then the rest in menu order. With a query, the usage boost is added to each match's score.
    public static func rank(_ commands: [MenuCommand], query: String, includeUnavailable: Bool = true, limit: Int = 200,
                            boost: (MenuCommand) -> Double) -> [MenuCommand] {
        let pool = includeUnavailable ? commands : commands.filter(\.isEnabled)
        let tokens = SearchText.queryTokens(query).map { Array($0.unicodeScalars) }
        var scored: [(MenuCommand, Double)] = []
        scored.reserveCapacity(pool.count)
        if tokens.isEmpty {
            for c in pool { scored.append((c, boost(c))) }
            // Stable on menu order for everything with no use.
            scored.sort { a, b in a.1 != b.1 ? a.1 > b.1 : a.0.id < b.0.id }
            return scored.prefix(limit).map(\.0)
        }
        for c in pool {
            if let s = score(tokens: tokens, key: c.search) {
                scored.append((c, s + (c.isEnabled ? enabledBonus : 0) + boost(c)))
            }
        }
        scored.sort { a, b in
            if a.1 != b.1 { return a.1 > b.1 }
            if a.0.title.count != b.0.title.count { return a.0.title.count < b.0.title.count }
            return a.0.id < b.0.id
        }
        return scored.prefix(limit).map(\.0)
    }
}
