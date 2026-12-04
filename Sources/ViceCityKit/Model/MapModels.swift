import Foundation

public struct MapCategory: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var group: String
    public var count: Int
    public var sourceID: String

    public var id: String { slug }
}

public struct MapPlace: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var name: String
    public var categorySlug: String
    public var categoryName: String
    public var group: String
    public var coordinate: GameCoordinate
    public var area: String?
    public var note: String?
    public var trust: Trust
    /// Tutte le fonti che concordano su questo luogo (dopo la deduplicazione).
    public var provenance: [Provenance]
}

extension MapPlace {
    /// Nome normalizzato per confronti e deduplicazione.
    public var normalizedName: String { TextNormalizer.key(name) }
}
