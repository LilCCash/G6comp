import Foundation

// Dettagli scaricati solo quando servono (scheda aperta) e messi in cache dal SourceManager.

// MARK: GTA Town API v1 (https://gtatown.com/api/v1, senza chiave, "Source: GTA Town" + url)

public struct HowToGet: Codable, Hashable, Sendable {
    public var method: String?
    public var text: String?
    public var vendor: String?
    public var price: Int?
}

public struct VehicleDetail: Codable, Hashable, Sendable {
    public var name: String
    public var url: String
    public var basedOn: [String]?
    public var howToGet: [HowToGet]?
    public var freeSpawn: Bool?
    public var note: String?
    public var verified: Bool?
    public var shareCard: String?
    public var price: Int?
    public var edition: [String]?
}

public struct WeaponWhere: Codable, Hashable, Sendable {
    public var area: String?
    public var text: String?
}

public struct WeaponDetail: Codable, Hashable, Sendable {
    public var name: String
    public var url: String
    public var basedOn: [String]?
    public var unlock: String?
    public var `where`: [WeaponWhere]?
    public var attachments: [String]?
    public var note: String?
    public var verified: Bool?
    public var shareCard: String?
}

public enum GTATownDetails {
    public static func vehicleDataset(slug: String) -> DatasetDescriptor? { dataset("vehicles", slug) }
    public static func weaponDataset(slug: String) -> DatasetDescriptor? { dataset("weapons", slug) }

    private static func dataset(_ kind: String, _ slug: String) -> DatasetDescriptor? {
        guard let enc = slug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://gtatown.com/api/v1/\(kind)/\(enc)") else { return nil }
        return DatasetDescriptor(id: "gtatown.api.\(kind).\(slug)", sourceID: GTATown.sourceID, url: url, minRefreshInterval: 7 * 86_400)
    }

    public static func parseVehicle(_ data: Data) throws -> VehicleDetail { try JSONDecoder.gtaTown.decode(VehicleDetail.self, from: data) }
    public static func parseWeapon(_ data: Data) throws -> WeaponDetail { try JSONDecoder.gtaTown.decode(WeaponDetail.self, from: data) }

    /// Immagini del veicolo in ordine di preferenza: foto dedicata (non per tutti), poi scheda statistiche.
    /// Gli URL sono quelli serviti pubblicamente dal sito; vengono scaricati su richiesta e messi in cache.
    /// Solo foto dedicate: la scheda condivisa (og) per i veicoli senza foto è un'immagine generica di un altro mezzo, quindi non si usa.
    public static func vehiclePhotoCandidates(slug: String, large: Bool = false) -> [URL] {
        let sizes = large ? ["588", "294"] : ["294", "588"]
        return sizes.compactMap { URL(string: "https://gtatown.com/img/pc/vehicles/\(slug)-\($0).webp") }
    }

    public static func vehicleImageCandidates(slug: String, shareCard: String?) -> [URL] {
        var urls = ["https://gtatown.com/img/pc/vehicles/\(slug)-588.webp", "https://gtatown.com/img/pc/vehicles/\(slug)-294.webp"]
        urls.append(shareCard ?? "https://gtatown.com/og/vehicle/\(slug).jpg")
        return urls.compactMap(URL.init(string:))
    }

    public static func weaponImageCandidates(slug: String, shareCard: String?) -> [URL] {
        [shareCard ?? "https://gtatown.com/og/weapon/\(slug).jpg"].compactMap(URL.init(string:))
    }
}

// MARK: gtadb.org (api.gtadb.org/landmarks, nessuna chiave, "experimental")

public struct LandmarkDetail: Codable, Hashable, Sendable {
    public var igAddress: String?
    public var igPhoto: String?
    public var rlAddress: String?
    public var rlPhoto: String?
    public var types: [String]?
}

private struct LandmarkEnvelope: Decodable { var results: [LandmarkDetail]; var status: String? }

public enum GTADB {
    public static let attribution = "GTA VI Landmarks Data (CC BY 4.0), map.gtadb.org"

    /// "gtadb:L25" (chiave GTA6Help) -> "L25".
    public static func landmarkID(fromPlaceID id: String) -> String? {
        guard let r = id.range(of: "gtadb:L") else { return nil }
        let rest = id[r.upperBound...]
        guard !rest.isEmpty, rest.allSatisfy(\.isNumber) else { return nil }
        return "L" + rest
    }

    public static func landmarkDataset(id: String) -> DatasetDescriptor? {
        guard let url = URL(string: "https://api.gtadb.org/landmarks?gta=6&id=\(id)") else { return nil }
        return DatasetDescriptor(id: "gtadb.landmark.\(id)", sourceID: "gtadb", url: url, minRefreshInterval: 30 * 86_400)
    }

    public static func parseLandmark(_ data: Data) throws -> LandmarkDetail? {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        return try d.decode(LandmarkEnvelope.self, from: data).results.first
    }
}

// MARK: Veicolo -> officina -> mappa

public enum WorkshopLinker {
    /// "2000s Bravado sports sedan, modded at Vice Auto Customs." -> ["Vice Auto Customs"].
    /// Il testo è nel campo `summary` di GTA Town (128 veicoli su 560): non si inventa nulla.
    public static func workshopNames(fromSummary summary: String?) -> [String] {
        guard let s = summary, let r = s.range(of: "modded at ", options: .caseInsensitive) else { return [] }
        var tail = String(s[r.upperBound...])
        if let end = tail.firstIndex(where: { $0 == "." || $0 == ";" }) { tail = String(tail[..<end]) }
        return tail.replacingOccurrences(of: " or ", with: ",").replacingOccurrences(of: " and ", with: ",")
            .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    /// Cerca l'officina tra i luoghi (categoria `mod-shops`) per nome normalizzato.
    public static func workshops(named name: String, in places: [MapPlace]) -> [MapPlace] {
        let key = TextNormalizer.key(name)
        return places.filter { $0.categorySlug == "mod-shops" && TextNormalizer.key($0.name) == key }
    }
}
