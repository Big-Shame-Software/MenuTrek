import Foundation

/// One step on the way to a menu item: the item's own title, plus what tells it apart from siblings with the same title.
///
/// Menus hold "twins" more often than you'd think: Option-key alternates with the same title (Finder's Go ▸ Enclosing
/// Folder, ⌘↑ and ⌥⌘↑), repeated groups (Xcode's Writing Direction ▸ Default under both "Paragraph" and "Selection"),
/// identical neighbours (Finder's File ▸ Compress, twice) and repeated page titles in Safari's History. A step records
/// the shortcut, the position among identical twins, how many there are, and the nearest uniquely named item above,
/// so a twin can be found again without guessing (D-0016).
public struct Step: Hashable, Sendable {
    public let title: String
    /// The item's keyboard shortcut as shown ("⌥⌘↑"), or "".
    public let shortcut: String
    /// How many siblings, this one included, share the title.
    public let sameTitle: Int
    /// Position, from 0, among the siblings that share both title and shortcut.
    public let ordinal: Int
    /// How many siblings share both title and shortcut.
    public let twins: Int
    /// The nearest sibling above whose title appears only once in the menu; nil when there is none.
    public let anchor: String?
    /// True when no other twin in the group has the same anchor, so the anchor alone tells this one apart.
    public let anchorUnique: Bool
    /// Position among the menu's titled items when read. Not part of the identity (menus shift); used only to check
    /// that finding an item again landed where it was.
    public let position: Int

    /// A step with no twins.
    public init(title: String, shortcut: String = "") {
        self.init(title: title, shortcut: shortcut, sameTitle: 1, ordinal: 0, twins: 1, anchor: nil, anchorUnique: true, position: 0)
    }

    public init(title: String, shortcut: String, sameTitle: Int, ordinal: Int, twins: Int, anchor: String?,
                anchorUnique: Bool, position: Int) {
        self.title = title
        self.shortcut = shortcut
        self.sameTitle = sameTitle
        self.ordinal = ordinal
        self.twins = twins
        self.anchor = anchor
        self.anchorUnique = anchorUnique
        self.position = position
    }

    // Identity and equality leave `position` out: an item that moved is still the same item.
    public static func == (a: Step, b: Step) -> Bool {
        a.title == b.title && a.shortcut == b.shortcut && a.sameTitle == b.sameTitle && a.ordinal == b.ordinal
            && a.twins == b.twins && a.anchor == b.anchor && a.anchorUnique == b.anchorUnique
    }

    public func hash(into h: inout Hasher) {
        h.combine(title); h.combine(shortcut); h.combine(ordinal); h.combine(twins); h.combine(anchor)
    }

    /// This step's part of a command's identity. Just the title when it is unique among its siblings, so commands
    /// without twins keep the identity (and usage history) they always had.
    var keyPart: String {
        if sameTitle <= 1 { return title }
        if twins <= 1 { return title + "\u{1F}" + shortcut }
        return title + "\u{1F}" + shortcut + "\u{1F}" + String(ordinal)
    }

    /// A short note that tells this twin apart on screen, or nil when the title (and shortcut) already do.
    var hint: String? {
        guard sameTitle > 1, twins > 1 else { return nil }
        if anchorUnique, let anchor { return "after “\(anchor)”" }
        return "\(ordinal + 1) of \(twins)"
    }
}

public enum Twins {
    /// The steps for one menu's items, in menu order. Items with an empty title (separators) must already be left out,
    /// the same way every time, so that positions and anchors match between reading and finding again.
    public static func steps(for siblings: [(title: String, shortcut: String)]) -> [Step] {
        var titleCount: [String: Int] = [:]
        for s in siblings { titleCount[s.title, default: 0] += 1 }

        struct Group: Hashable { let title: String; let shortcut: String }
        var groups: [Group: [Int]] = [:]
        for (i, s) in siblings.enumerated() { groups[Group(title: s.title, shortcut: s.shortcut), default: []].append(i) }

        var anchors = [String?](repeating: nil, count: siblings.count)
        for i in siblings.indices {
            var j = i - 1
            while j >= 0 && (titleCount[siblings[j].title] ?? 1) > 1 { j -= 1 }   // skip every twin, not only this one's
            anchors[i] = j >= 0 ? siblings[j].title : nil
        }

        return siblings.enumerated().map { i, s in
            let members = groups[Group(title: s.title, shortcut: s.shortcut)] ?? [i]
            let sharedAnchor = members.filter { anchors[$0] == anchors[i] }.count
            return Step(title: s.title, shortcut: s.shortcut, sameTitle: titleCount[s.title] ?? 1,
                        ordinal: members.firstIndex(of: i) ?? 0, twins: members.count,
                        anchor: anchors[i], anchorUnique: sharedAnchor == 1, position: i)
        }
    }
}
