import Foundation

/// Fuzzy ranking of menu commands against a typed query.
///
/// Each word of the query must appear, letters in order but not necessarily together, in the command's title or, at a
/// lower weight, in its menu path. Letters at the start of a word and letters next to each other score more, gaps
/// score less, so "sa" ranks "Save As…" above "Show All Tabs" and "exp pdf" finds "File ▸ Export ▸ PDF…".
public enum Matcher {
    // Scoring weights. Kept together so the tests describe their effect, not their values.
    static let letter = 1.0
    static let wordStart = 8.0
    static let together = 4.0
    static let gapCost = 0.3
    static let leadCostLimit = 3.0
    static let prefixBonus = 6.0
    static let exactBonus = 10.0
    static let pathWeight = 0.5
    static let enabledBonus = 2.0

    /// The commands that match `query`, best first. With an empty query, every command in menu order.
    public static func rank(_ commands: [MenuCommand], query: String, includeUnavailable: Bool = true, limit: Int = 200) -> [MenuCommand] {
        rank(commands, query: query, includeUnavailable: includeUnavailable, limit: limit, boost: { _ in 0 })
    }

    /// The score of a command for already-folded query words, or nil when some word matches neither title nor path.
    public static func score(tokens: [[Unicode.Scalar]], key: SearchKey) -> Double? {
        var total = 0.0
        for token in tokens {
            if let s = key.title.compactMap({ score(token: token, in: $0) }).max() {
                total += s
            } else if let s = key.path.compactMap({ score(token: token, in: $0) }).max() {
                total += s * pathWeight
            } else {
                return nil
            }
        }
        return total
    }

    /// The best placement of `token`'s letters, in order, inside `text`; nil when they don't all appear.
    ///
    /// A dynamic programme over (letter of token, position in text) that keeps a running best for the gap case, so it
    /// runs in O(token × text) rather than trying every placement.
    public static func score(token: [Unicode.Scalar], in text: [Unicode.Scalar]) -> Double? {
        let m = token.count, n = text.count
        guard m > 0, m <= n else { return m == 0 ? 0 : nil }
        let none = -Double.infinity

        var starts = [Bool](repeating: false, count: n)
        for i in 0..<n {
            starts[i] = i == 0 || isWordStart(prev: text[i - 1], current: text[i])
        }
        func at(_ i: Int) -> Double { letter + (starts[i] ? wordStart : 0) }

        var prev = [Double](repeating: none, count: n)
        for i in 0..<n where text[i] == token[0] {
            prev[i] = at(i) - min(Double(i) * 0.1, leadCostLimit)
        }
        var cur = [Double](repeating: none, count: n)
        for j in 1..<m {
            var runBest = none                  // best of prev[k] + gapCost * k over every k < i
            for i in 0..<n {
                cur[i] = none
                if i >= 1, text[i] == token[j] {
                    var best = none
                    if prev[i - 1] > none { best = prev[i - 1] + together }
                    if runBest > none { best = max(best, runBest - gapCost * Double(i - 1)) }
                    if best > none { cur[i] = best + at(i) }
                }
                if prev[i] > none { runBest = max(runBest, prev[i] + gapCost * Double(i)) }
            }
            swap(&prev, &cur)
        }
        guard var best = prev.max(), best > none else { return nil }
        if text.starts(with: token) { best += prefixBonus }
        if text.count == token.count { best += exactBonus }
        return best - Double(n) * 0.02
    }

    private static func isWordStart(prev: Unicode.Scalar, current: Unicode.Scalar) -> Bool {
        let p = prev.properties, c = current.properties
        if !(p.isAlphabetic || p.numericType != nil) { return true }       // after a space or punctuation
        if c.numericType != nil && p.numericType == nil { return true }   // "Zoom200" style digit runs
        return false
    }
}
