import Foundation
import Testing
@testable import MenuTrekKit

private let menu: [MenuCommand] = [
    MenuCommand(id: 0, title: "New", path: ["File"]),
    MenuCommand(id: 1, title: "Save", path: ["File"]),
    MenuCommand(id: 2, title: "Show Sidebar", path: ["View"]),
    MenuCommand(id: 3, title: "Show Toolbar", path: ["View"]),
    MenuCommand(id: 4, title: "Sort Lines", path: ["Text"]),
]
private let now = Date(timeIntervalSince1970: 2_000_000_000)
private let day: TimeInterval = 86_400

private func titles(_ h: UsageHistory, _ q: String, app: String = "com.example.editor") -> [String] {
    Matcher.rank(menu, query: q, boost: { h.boost(app: app, command: $0, now: now) }).map(\.title)
}

@Test func unusedHistoryChangesNothing() {
    let h = UsageHistory(salt: "00")
    #expect(titles(h, "") == menu.map(\.title))
    #expect(titles(h, "s") == Matcher.rank(menu, query: "s").map(\.title))
}

@Test func usedCommandsComeFirstWithNoQuery() {
    var h = UsageHistory(salt: "00")
    h.record(app: "com.example.editor", command: menu[4], at: now)
    h.record(app: "com.example.editor", command: menu[2], at: now - 30 * day)
    // Sort Lines (today) before Show Sidebar (a month ago), then the rest in menu order.
    #expect(titles(h, "") == ["Sort Lines", "Show Sidebar", "New", "Save", "Show Toolbar"])
}

@Test func frequentUseLiftsAMatch() {
    var h = UsageHistory(salt: "00")
    #expect(titles(h, "show").first == "Show Sidebar")
    for _ in 0..<5 { h.record(app: "com.example.editor", command: menu[3], at: now - day) }
    #expect(titles(h, "show").first == "Show Toolbar")
}

@Test func moreRecentBeatsEqualCount() {
    var h = UsageHistory(salt: "00")
    h.record(app: "com.example.editor", command: menu[2], at: now - 60 * day)
    h.record(app: "com.example.editor", command: menu[3], at: now - 1 * day)
    #expect(titles(h, "show").first == "Show Toolbar")
}

@Test func usageNeverMakesANonMatchAppear() {
    var h = UsageHistory(salt: "00")
    for _ in 0..<50 { h.record(app: "com.example.editor", command: menu[0], at: now) }
    #expect(!titles(h, "sidebar").contains("New"))
}

@Test func usageIsPerApp() {
    var h = UsageHistory(salt: "00")
    h.record(app: "com.example.editor", command: menu[4], at: now)
    #expect(titles(h, "", app: "com.example.other") == menu.map(\.title))
}

@Test func keysHideTitlesAndDependOnSalt() {
    let a = UsageHistory(salt: "aa"), b = UsageHistory(salt: "bb")
    let k = a.key(app: "com.example.editor", command: menu[1])
    #expect(k.count == 64)
    #expect(!k.contains("Save"))
    #expect(k == a.key(app: "com.example.editor", command: menu[1]))
    #expect(k != b.key(app: "com.example.editor", command: menu[1]))
    // Path and title boundaries matter: ["File"] + "Save" isn't ["File Save"] + "".
    let joined = MenuCommand(id: 9, title: "File", path: ["Save"])
    #expect(a.key(app: "x", command: joined) != a.key(app: "x", command: MenuCommand(id: 9, title: "Save", path: ["File"])))
}

@Test func historySurvivesEncoding() throws {
    var h = UsageHistory()
    h.record(app: "com.example.editor", command: menu[1], at: now)
    let data = try JSONEncoder().encode(h)
    #expect(!String(decoding: data, as: UTF8.self).contains("Save"))
    let back = try JSONDecoder().decode(UsageHistory.self, from: data)
    #expect(back == h)
    #expect(back.format == "menutrek-usage/1")
}

@Test func clearForgetsEverything() {
    var h = UsageHistory(salt: "00")
    h.record(app: "com.example.editor", command: menu[1], at: now)
    h.clear()
    #expect(h.entries.isEmpty)
    #expect(titles(h, "") == menu.map(\.title))
}

@Test func pruneKeepsTheMostUseful() {
    var h = UsageHistory(salt: "00")
    let favourite = MenuCommand(id: 0, title: "Favourite", path: ["File"])
    for _ in 0..<20 { h.record(app: "a", command: favourite, at: now) }
    for i in 0..<(UsageHistory.limit + 5) {
        h.record(app: "a", command: MenuCommand(id: i, title: "Item \(i)", path: ["Old"]), at: now - 90 * day)
    }
    #expect(h.entries.count <= UsageHistory.limit)
    #expect(h.boost(app: "a", command: favourite, now: now) > 0)
}
