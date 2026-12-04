import Foundation

/// Modelli interni dei cataloghi. Decodificano il JSON di GTA Town (campi in snake_case,
/// usare `JSONDecoder.gtaTown`). I campi corrispondono a quelli elencati in `fields` di ogni file.
/// Altre fonti (es. vice-city.app) vanno convertite in questi stessi tipi dal relativo parser.

public enum GTATown {
    public static let sourceID = "gtatown"
    public static let attribution = "Source: gtatown.com"

    public static func provenance(url: String) -> Provenance {
        Provenance(sourceID: sourceID, url: url, attribution: attribution)
    }
}

public extension JSONDecoder {
    static var gtaTown: JSONDecoder {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }
}

public struct Vehicle: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var type: String
    public var `class`: String?
    public var manufacturer: String?
    public var speed: Double?
    public var acceleration: Double?
    public var handling: Double?
    public var offroad: Double?
    public var strength: Double?
    public var topSpeedMph: Int?
    public var seats: Int?
    public var drivetrain: String?
    public var price: Int?
    public var realLife: String?
    public var edition: String?
    public var mode: String?
    public var spoiler: Bool
    public var summary: String?
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}

public struct Weapon: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var `class`: String?
    public var manufacturer: String?
    public var damage: Double?
    public var fireRate: Double?
    public var accuracy: Double?
    public var range: Double?
    public var clipSize: Int?
    public var price: Int?
    public var unlock: String?
    public var attachments: String?
    public var realLife: String?
    public var edition: String?
    public var spoiler: Bool
    public var summary: String?
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}

public struct Mission: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var order: Int?
    public var chapter: String?
    public var protagonist: String?
    public var spoiler: Bool
    public var summary: String?
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}

public struct Cheat: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var category: String?
    public var effect: String?
    public var inputs: String?
    public var hold: String?
    public var phoneNumber: String?
    public var platforms: String?
    public var disablesTrophies: Bool
    public var disablesSaving: Bool
    public var spoiler: Bool
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}

public struct Trophy: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var description: String?
    public var grade: String?
    public var gamerscore: Int?
    public var hidden: Bool
    public var missable: Bool
    public var spoiler: Bool
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}

public struct Challenge: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var category: String?
    public var requirement: String?
    public var target: Double?
    public var missable: Bool
    public var quickWin: Bool
    public var spoiler: Bool
    public var url: String

    public var id: String { slug }
    public var provenance: Provenance { GTATown.provenance(url: url) }
}
