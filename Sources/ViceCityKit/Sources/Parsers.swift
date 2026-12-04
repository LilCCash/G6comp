import Foundation

/// Risultato di un parsing: gli elementi non decodificabili vengono contati, non fanno fallire il file.
public struct ParseResult<T: Sendable>: Sendable {
    public var items: [T]
    public var skipped: Int
    /// Data di aggiornamento dichiarata dalla fonte (`updated`).
    public var upstreamUpdated: String?
}

struct Skip: Decodable {}

struct LossyList<T: Decodable>: Decodable {
    var items: [T] = []
    var skipped = 0

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        while !c.isAtEnd {
            do { items.append(try c.decode(T.self)) } catch {
                skipped += 1
                _ = try? c.decode(Skip.self) // avanza oltre l'elemento difettoso
            }
        }
    }
}

public enum ParseError: Error, Equatable {
    case emptyPayload
    case missingList(String)
}

// MARK: - GTA Town (busta con `entries`)

private struct TownEnvelope<T: Decodable>: Decodable {
    var updated: String?
    var entries: LossyList<T>
}

public enum GTATownParser {
    public static func parse<T: Decodable & Sendable>(_ type: T.Type, from data: Data) throws -> ParseResult<T> {
        guard !data.isEmpty else { throw ParseError.emptyPayload }
        let env = try JSONDecoder.gtaTown.decode(TownEnvelope<T>.self, from: data)
        return ParseResult(items: env.entries.items, skipped: env.entries.skipped, upstreamUpdated: env.updated)
    }

    private struct RawMapRow: Decodable {
        var slug: String
        var name: String
        var category: String
        var area: String?
        var county: String?
        var mapX: Double?
        var mapY: Double?
        var url: String
        var sources: String?
    }

    /// locations.json / collectibles.json: dati "community map", non coperti dalla licenza GTA Town.
    /// Importati solo se l'utente abilita la fonte; ogni riga conserva le sue fonti originali.
    public static func parseMapPlaces(from data: Data, group: String) throws -> ParseResult<MapPlace> {
        let raw = try parse(RawMapRow.self, from: data)
        let places: [MapPlace] = raw.items.compactMap { r in
            guard let mx = r.mapX, let my = r.mapY else { return nil }
            let slug = TextNormalizer.normalize(r.category).replacingOccurrences(of: " ", with: "-")
            let credit = "Compiled by gtatown.com from community maps" + (r.sources.map { ": \($0)" } ?? "")
            return MapPlace(
                id: "gtatown:" + r.slug, name: r.name,
                categorySlug: "gtatown-" + slug, categoryName: r.category, group: group,
                coordinate: GameCoordinate(gtaTownMapX: mx, mapY: my),
                area: r.area, note: nil, trust: .community,
                provenance: [Provenance(sourceID: "gtatown-map", url: r.url, attribution: credit)])
        }
        return ParseResult(items: places, skipped: raw.skipped + (raw.items.count - places.count), upstreamUpdated: raw.upstreamUpdated)
    }
}

// MARK: - GTA6Help (`items`, coordinate in metri di gioco)

private struct HelpSourceInfo: Decodable { var id: String; var attribution: String }

private struct HelpPlaceRow: Decodable {
    var key: String
    var name: String
    var category: String
    var categoryName: String
    var group: String
    var x: Double
    var y: Double
    var area: String?
    var near: String?
    var note: String?
    var mapUrl: String?
    var source: String
}

private struct HelpPlacesFile: Decodable {
    var updated: String?
    var sources: [HelpSourceInfo]?
    var items: LossyList<HelpPlaceRow>
}

private struct HelpCategoryRow: Decodable {
    var slug: String
    var name: String
    var group: String
    var count: Int
    var source: String
}

private struct HelpCategoriesFile: Decodable {
    var updated: String?
    var items: LossyList<HelpCategoryRow>
}

public enum GTA6HelpParser {
    public static let sourceID = "gta6help-map"

    public static func parsePlaces(from data: Data) throws -> ParseResult<MapPlace> {
        guard !data.isEmpty else { throw ParseError.emptyPayload }
        let file = try JSONDecoder().decode(HelpPlacesFile.self, from: data)
        let credit = Dictionary(uniqueKeysWithValues: (file.sources ?? []).map { ($0.id, $0.attribution) })
        let places = file.items.items.map { r in
            MapPlace(
                id: "gta6help:" + r.key, name: r.name.trimmingCharacters(in: CharacterSet(charactersIn: "\" ")),
                categorySlug: r.category, categoryName: IT.category(slug: r.category, fallback: r.categoryName), group: r.group,
                coordinate: GameCoordinate(x: r.x, y: r.y),
                area: r.area ?? r.near, note: r.note,
                // Le posizioni inserite a mano da GTA6Help (negozi, car meet) sono approssimate.
                trust: r.source == "gta6help" ? .unverified : .community,
                provenance: [Provenance(
                    sourceID: r.source, url: r.mapUrl,
                    attribution: (credit[r.source] ?? "Via gta6help.com/map/data/"))])
        }
        return ParseResult(items: places, skipped: file.items.skipped, upstreamUpdated: file.updated)
    }

    public static func parseCategories(from data: Data) throws -> ParseResult<MapCategory> {
        guard !data.isEmpty else { throw ParseError.emptyPayload }
        let file = try JSONDecoder().decode(HelpCategoriesFile.self, from: data)
        let cats = file.items.items.map {
            MapCategory(slug: $0.slug, name: IT.category(slug: $0.slug, fallback: $0.name), group: $0.group, count: $0.count, sourceID: $0.source)
        }
        return ParseResult(items: cats, skipped: file.items.skipped, upstreamUpdated: file.updated)
    }
}
