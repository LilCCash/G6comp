import Foundation

public enum Protagonist: String, Codable, CaseIterable, Sendable, Identifiable {
    case jason, lucia
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

/// Capo di abbigliamento (catalogo GTA6Help). I prezzi sono quelli delle colorazioni nei negozi.
public struct ClothingItem: Identifiable, Hashable, Codable, Sendable {
    public var id: String                 // slug
    public var name: String
    public var type: String               // tops, jackets, shoes, headwear…
    public var brand: String?
    public var who: [String]              // "jason", "lucia"
    public var how: String                // store | wardrobe | collectible …
    public var stores: [String]
    public var hexes: [String]
    public var prices: [Int]
    public var minPrice: Int?
    public var maxPrice: Int?
    /// Foto di un giocatore (GTA6Help): colore fotografato e autore.
    public var photoSlug: String? = nil
    public var photoColor: String? = nil
    public var photoBy: String? = nil

    public var photoURL: URL? { photoSlug.flatMap { URL(string: "https://gta6help.com/images/clothing/\(id)-\($0).webp") } }

    public var url: URL? { URL(string: "https://gta6help.com/clothing/\(id)/") }
    public func fits(_ p: Protagonist) -> Bool { who.contains(p.rawValue) }

    public static let typeTitles: [String: String] = [
        "tops": "Magliette e top", "jackets": "Giacche", "bottoms": "Pantaloni", "shorts": "Pantaloncini", "one-pieces": "Abiti interi",
        "sets": "Completi", "swimwear": "Costumi", "shoes": "Scarpe", "headwear": "Cappelli", "eyewear": "Occhiali", "masks": "Maschere",
        "jewelry": "Gioielli", "watches": "Orologi", "accessories": "Accessori", "other": "Altro"
    ]
    public var typeTitle: String { Self.typeTitles[type] ?? type.capitalized }
    public var howTitle: String { IT.howObtained(how) }
}

public enum BeautyKind: String, Codable, CaseIterable, Sendable {
    case hairstyle, hairColour = "hair-colour", facialHair = "facial-hair", facialColour = "facial-colour", creative, tattoo

    public var title: String {
        switch self {
        case .hairstyle: "Acconciature"
        case .hairColour: "Colori capelli"
        case .facialHair: "Barba e baffi"
        case .facialColour: "Colori barba"
        case .creative: "Stili creativi"
        case .tattoo: "Tatuaggi"
        }
    }
}

/// Acconciatura, barba, colore o tatuaggio (GTA Town, pagine Hair & beauty).
public struct BeautyItem: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var kind: BeautyKind
    public var name: String
    public var zone: String?              // solo tatuaggi: head, torso, right-arm…
    public var who: [String]
    public var price: Int?
    public var places: [String]           // saloni / studi (nomi leggibili)
    public var colourCount: Int?
    public var hexes: [String]

    public func fits(_ p: Protagonist) -> Bool { who.contains(p.rawValue) }
    public var zoneTitle: String? { zone.map(IT.zone) }
}

public enum StyleCredits {
    public static let clothing = "Data: gta6help.com (catalogo abbigliamento)"
    public static let beauty = "Source: gtatown.com (Hair & beauty)"
    public static let vehicleParts = "Source: gtatown.com"
}

/// Voce di un indice GTA6Help (segreti, soldi, proprietà): titolo, stato dichiarato dal sito e sintesi.
/// L'app non copia l'articolo: mostra l'indice e rimanda alla pagina originale.
public struct HubArticle: Identifiable, Hashable, Codable, Sendable {
    public var id: String            // "<sezione>/<slug>"
    public var section: String
    public var slug: String
    public var title: String
    public var status: String?       // Confirmed / Reported / …
    public var summary: String?
    public var date: String?
    public var url: URL? { URL(string: "https://gta6help.com/\(section)/\(slug)/") }

    public var statusTitle: String {
        switch status?.lowercased() {
        case "confirmed": "Confermato"
        case "reported": "Riportato (non confermato da Rockstar)"
        case "speculation": "Ipotesi"
        case "rumor", "rumour": "Voce non verificata"
        case let other?: other
        default: "Stato non indicato"
        }
    }
}

public enum GTA6HelpHub {
    public static let sections = ["secrets", "money", "properties"]

    public static func dataset(section: String) -> DatasetDescriptor? {
        guard sections.contains(section), let url = URL(string: "https://gta6help.com/\(section)/") else { return nil }
        return DatasetDescriptor(id: "gta6help.hub.\(section)", sourceID: "gta6help-pages", url: url, minRefreshInterval: 3 * 86_400, accept: "text/html")
    }

    public static func parse(html: Data, section: String) throws -> ParseResult<HubArticle> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        let cards = page.components(separatedBy: "<article").dropFirst()
        var skipped = 0
        var seen = Set<String>()
        var items: [HubArticle] = []
        for card in cards {
            guard let a = HTMLScan.first("<h3[^>]*><a[^>]*href=\"/\(section)/([a-z0-9-]+)/\"[^>]*>(.*?)</a></h3>", in: card) else { continue }
            guard seen.insert(a[1]).inserted else { skipped += 1; continue }
            items.append(HubArticle(
                id: "\(section)/\(a[1])", section: section, slug: a[1], title: HTMLScan.text(a[2]),
                status: HTMLScan.first(">(Confirmed|Reported|Speculation|Rumou?r|Unconfirmed|Debunked)</span>", in: card)?[1],
                summary: HTMLScan.first("</h3><p[^>]*>(.*?)</p>", in: card).map { HTMLScan.text($0[1]) },
                date: HTMLScan.first("<time dateTime=\"([0-9-]+)\"", in: card)?[1]))
        }
        guard !items.isEmpty else { throw ParseError.missingList("article") }
        return ParseResult(items: items, skipped: skipped, upstreamUpdated: nil)
    }
}
