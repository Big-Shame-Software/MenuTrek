import Testing
@testable import MenuTrekKit

/// A small menu tree shaped like a text editor's, with duplicate titles and nested paths.
private let sample: [MenuCommand] = {
    let rows: [([String], String, Bool)] = [
        (["File"], "New", true),
        (["File"], "Save", true),
        (["File"], "Save As…", true),
        (["File", "Export"], "PDF…", true),
        (["File", "Export"], "HTML…", false),
        (["View"], "Show All Tabs", true),
        (["View"], "Show Sidebar", true),
        (["Window"], "Show All", true),
        (["Text"], "Zap Gremlins…", true),
        (["Text"], "Convert to ASCII", true),
        (["Format"], "Résumé Layout", true),
        (["Edit", "Find"], "Find Next", true),
        (["Edit", "Find"], "Use Selection", true),
        (["Help"], "Find Help Topics", true),
    ]
    return rows.enumerated().map { MenuCommand(id: $0.offset, title: $0.element.1, path: $0.element.0, isEnabled: $0.element.2) }
}()

private func titles(_ query: String, unavailable: Bool = true) -> [String] {
    Matcher.rank(sample, query: query, includeUnavailable: unavailable).map(\.title)
}

@Test func emptyQueryListsEverythingInMenuOrder() {
    #expect(titles("") == sample.map(\.title))
    #expect(titles("   ") == sample.map(\.title))
}

@Test func wordStartsBeatScatteredLetters() {
    #expect(titles("sa").first == "Save As…")
    #expect(titles("sat").first == "Show All Tabs")
}

@Test func everyWordMustMatch() {
    #expect(titles("show tabs") == ["Show All Tabs"])
    #expect(titles("show xyz").isEmpty)
}

@Test func pathWordsFindNestedItems() {
    #expect(titles("export pdf").first == "PDF…")
}

@Test func titleMatchRanksAbovePathOnlyMatch() {
    // "Use Selection" matches "find" only through its path (Edit ▸ Find); the two titles containing "Find" come first.
    let r = titles("find")
    #expect(r.contains("Use Selection"))
    #expect(r.firstIndex(of: "Use Selection")! > r.firstIndex(of: "Find Next")!)
    #expect(r.firstIndex(of: "Use Selection")! > r.firstIndex(of: "Find Help Topics")!)
}

@Test func accentsAndCaseAreIgnored() {
    #expect(titles("RESUME").first == "Résumé Layout")
    #expect(titles("résumé").first == "Résumé Layout")
}

@Test func lettersMustComeInOrder() {
    #expect(titles("ezs").isEmpty)                 // no title or path has e, then z, then s, in that order
    #expect(titles("zg").first == "Zap Gremlins…")
}

@Test func exactTitleWinsOverLongerOnes() {
    #expect(titles("save").first == "Save")
    #expect(titles("show all").first == "Show All")
}

@Test func unavailableCommandsCanBeLeftOut() {
    #expect(titles("html").contains("HTML…"))
    #expect(!titles("html", unavailable: false).contains("HTML…"))
}

@Test func enabledBeatsDisabledAtEqualScore() {
    let a = MenuCommand(id: 0, title: "Print", path: ["File"], isEnabled: false)
    let b = MenuCommand(id: 1, title: "Print", path: ["Edit"], isEnabled: true)
    #expect(Matcher.rank([a, b], query: "print").map(\.id) == [1, 0])
}

@Test func tokenLongerThanTextNeverMatches() {
    #expect(Matcher.score(token: Array("abcdef".unicodeScalars), in: Array("abc".unicodeScalars)) == nil)
}

@Test func largeMenuRanksQuickly() {
    var many: [MenuCommand] = []
    for i in 0..<2000 {
        many.append(MenuCommand(id: i, title: "Command number \(i) with a long-ish title", path: ["Menu \(i % 12)", "Sub \(i % 7)"]))
    }
    let clock = ContinuousClock()
    let elapsed = clock.measure {
        for q in ["c", "cm", "cmd n", "number 19", "long title", "menu 3 sub"] { _ = Matcher.rank(many, query: q) }
    }
    // Six keystrokes over 2,000 commands. Measured about 0.5 s in a Debug build and 0.09 s optimized (2026-12-03);
    // the target is 30 ms per keystroke optimized. This bound catches an accidental slowdown of several times.
    #expect(elapsed < .seconds(1.5))
}

/// The best score over every placement of the token's letters, found by trying them all. Uses the same weights as
/// the matcher, so it checks the dynamic programme's search, not the weights.
private func bruteForce(_ token: [Unicode.Scalar], _ text: [Unicode.Scalar]) -> Double? {
    let m = token.count, n = text.count
    guard m > 0, m <= n else { return nil }
    func start(_ i: Int) -> Bool {
        if i == 0 { return true }
        let p = text[i - 1].properties, c = text[i].properties
        if !(p.isAlphabetic || p.numericType != nil) { return true }
        return c.numericType != nil && p.numericType == nil
    }
    var best: Double?
    func go(_ j: Int, _ from: Int, _ placed: [Int]) {
        if j == m {
            var s = 0.0
            for (k, i) in placed.enumerated() {
                s += Matcher.letter + (start(i) ? Matcher.wordStart : 0)
                if k == 0 { s -= min(Double(i) * 0.1, Matcher.leadCostLimit) }
                else if placed[k - 1] == i - 1 { s += Matcher.together }
                else { s -= Matcher.gapCost * Double(i - placed[k - 1] - 1) }
            }
            best = max(best ?? -.infinity, s)
            return
        }
        guard from < n else { return }
        for i in from..<n where text[i] == token[j] { go(j + 1, i + 1, placed + [i]) }
    }
    go(0, 0, [])
    guard var b = best else { return nil }
    if text.starts(with: token) { b += Matcher.prefixBonus }
    if text.count == token.count { b += Matcher.exactBonus }
    return b - Double(n) * 0.02
}

@Test func dynamicProgrammeMatchesBruteForce() {
    var rng = SystemRandomNumberGenerator()
    let alphabet = Array("ab c-1".unicodeScalars)
    for _ in 0..<400 {
        let text = (0..<Int.random(in: 1...10, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! }
        let token = (0..<Int.random(in: 1...4, using: &rng)).map { _ in alphabet.randomElement(using: &rng)! }
        let dp = Matcher.score(token: token, in: text)
        let bf = bruteForce(token, text)
        #expect((dp == nil) == (bf == nil), "\(String(String.UnicodeScalarView(token))) in \(String(String.UnicodeScalarView(text)))")
        if let dp, let bf { #expect(abs(dp - bf) < 1e-9) }
    }
}

@Test func emptyAndHugeTextsAreSafe() {
    #expect(Matcher.rank([MenuCommand(id: 0, title: "", path: [])], query: "a").isEmpty)
    let long = String(repeating: "word ", count: 2000)
    #expect(Matcher.rank([MenuCommand(id: 0, title: long, path: [])], query: "w w w").count == 1)
}
