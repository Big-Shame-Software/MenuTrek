import Foundation

/// Text folded for searching: case, accents and width removed, so "resume" finds "Résumé" and "ＡＢＣ" finds "ABC".
/// Non-Latin titles also get a Latin spelling, so "fairu" finds "ファイル" as well as the original script.
public enum SearchText {
    /// The searchable forms of `text`: always the folded original, plus a folded Latin transliteration when the text
    /// has letters outside Latin and that transliteration differs.
    public static func variants(_ text: String) -> [String] {
        let folded = fold(text)
        guard folded.unicodeScalars.contains(where: { $0.value > 0x24F && $0.properties.isAlphabetic }),
              let latin = text.applyingTransform(.toLatin, reverse: false) else { return [folded] }
        let foldedLatin = fold(latin)
        return foldedLatin == folded || foldedLatin.isEmpty ? [folded] : [folded, foldedLatin]
    }

    /// Lower case, no accents, no width differences; ellipses removed and runs of spaces collapsed to one.
    public static func fold(_ text: String) -> String {
        let f = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacingOccurrences(of: "…", with: " ")
            .replacingOccurrences(of: "...", with: " ")
        return f.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// The words of a typed query, folded the same way as menu text.
    public static func queryTokens(_ query: String) -> [String] {
        fold(query).split(separator: " ").map(String.init)
    }
}

/// The folded forms of one command, computed once when the menu is read.
public struct SearchKey: Hashable, Sendable {
    /// Each searchable form of the title (see `SearchText.variants`).
    public let title: [[Unicode.Scalar]]
    /// Each searchable form of the path, menus joined by spaces.
    public let path: [[Unicode.Scalar]]

    public init(title: String, path: [String]) {
        self.title = SearchText.variants(title).map { Array($0.unicodeScalars) }
        self.path = path.isEmpty ? [] : SearchText.variants(path.joined(separator: " ")).map { Array($0.unicodeScalars) }
    }
}
