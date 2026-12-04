import Foundation

// MARK: Guide (API ufficiale GTA Town /api/v1/guides/<topic>)

public struct GuideBullet: Hashable, Codable, Sendable {
    public var lead: String?
    public var text: String
}

public struct GuideSection: Identifiable, Hashable, Codable, Sendable {
    public var id: String { title }
    public var title: String
    public var bullets: [GuideBullet]
}

public struct GuideDoc: Hashable, Codable, Sendable {
    public var name: String
    public var url: String?
    public var answer: String?
    public var facts: [String]          // "missions: 22"
    public var sections: [GuideSection]
    public var faq: [FAQ]
    public var updated: String?
    public struct FAQ: Hashable, Codable, Sendable { public var q: String; public var a: String }
}

// MARK: Soldi

public struct MoneyMethod: Identifiable, Hashable, Codable, Sendable {
    public var id: String               // ancora della pagina (es. "apollo-warehouse")
    public var rank: Int
    public var name: String
    public var detail: String
    public var pay: String              // "$8.6k to $11.3k"
    public var chapter: String          // "Chapter 1"
    public var chapterNumber: Int? { Int(chapter.filter(\.isNumber)) }
}

// MARK: Missables

public struct Missable: Identifiable, Hashable, Codable, Sendable {
    public var id: String               // slug GTA Town
    public var chapterTitle: String     // "Chapter 1: Just Like Paradise"
    public var chapter: Int
    public var title: String
    public var detail: String
    public var mission: String?         // missione dopo la quale si perde
    /// Il sito nasconde il testo (spoiler): si conserva solo l'esistenza della voce, mai il suo slug in chiaro.
    public var hidden: Bool = false
}

// MARK: Rapine e casseforti

public struct RobberySpot: Identifiable, Hashable, Codable, Sendable {
    public var id: String { slug }
    public var slug: String             // slug luogo GTA Town (per la posizione)
    public var name: String
    public var county: String
}

public struct RobberyRow: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var name: String
    public var details: String          // "Downtown, Vice City · Large · Vault"
    public var take: String?            // "$100,000-$150,000"
    public var chips: [String]
    public var mapSlug: String?
}

public struct RobberyGroup: Identifiable, Hashable, Codable, Sendable {
    public var id: String { title }
    public var title: String
    public var rows: [RobberyRow]
}

public struct RobberyIndex: Hashable, Codable, Sendable {
    public var spots: [RobberySpot]
    public var groups: [RobberyGroup]
}

public struct SafeCode: Identifiable, Hashable, Codable, Sendable {
    public var id: String               // slug pagina codice
    public var county: String
    public var name: String
    public var area: String
    public var clue: String
    public var code: String             // "0300" (zeri iniziali!) oppure "Random"
    public var unconfirmed: Bool
    public var locationSlug: String?    // slug luogo GTA Town → coordinate via API
    public var hasDetailPage = true
    public var url: URL? { hasDetailPage ? URL(string: "https://gtatown.com/robberies/safe-codes/\(id)") : nil }
    public var isRandom: Bool { !code.contains(where: \.isNumber) }
}

/// Posizione risolta da `/api/v1/locations/<slug>` (x, y = pixel mappa GTA Town).
public struct TownLocation: Hashable, Codable, Sendable {
    public var name: String
    public var area: String?
    public var county: String?
    public var description: String?
    public var steps: [String]
    public var coordinate: GameCoordinate
}
