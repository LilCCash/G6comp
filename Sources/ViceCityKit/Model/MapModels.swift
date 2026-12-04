import Foundation

public struct MapCategory: Identifiable, Hashable, Codable, Sendable {
    public var slug: String
    public var name: String
    public var group: String
    public var count: Int
    public var sourceID: String

    public var id: String { slug }

    public init(slug: String, name: String, group: String, count: Int, sourceID: String) {
        self.slug = slug; self.name = name; self.group = group; self.count = count; self.sourceID = sourceID
    }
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

    public init(id: String, name: String, categorySlug: String, categoryName: String, group: String, coordinate: GameCoordinate,
                area: String? = nil, note: String? = nil, trust: Trust, provenance: [Provenance]) {
        self.id = id; self.name = name; self.categorySlug = categorySlug; self.categoryName = categoryName; self.group = group
        self.coordinate = coordinate; self.area = area; self.note = note; self.trust = trust; self.provenance = provenance
    }
}

extension MapPlace {
    /// Nome normalizzato per confronti e deduplicazione.
    public var normalizedName: String { TextNormalizer.key(name) }
}
