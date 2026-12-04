import Foundation

// vice-city.app API (https://vice-city.app/developers, OpenAPI 3.1). Richiede una chiave personale
// (header x-api-key). Piano gratuito: 5 richieste/giorno, 25 risultati per pagina, quindi la sincronizzazione
// è incrementale: poche pagine al giorno, riprende da dove si era fermata. Credito richiesto: "vice-city.app".

public struct VCSource: Codable, Hashable, Sendable {
    public var url: String
    public var site: String?
}

public struct VCEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var type: String
    public var slug: String
    public var name: String
    public var summary: String?
    public var attributes: [String: JSONValue]
    public var reliability: String?
    public var spoiler: Bool?
    public var verifiedInGame: Bool?
    public var sources: [VCSource]?
    public var url: String?
    public var updatedAt: String?

    public func text(_ key: String) -> String? { attributes[key]?.text() }
    public func number(_ key: String) -> Double? { attributes[key]?.number }
    public var isSpoiler: Bool { spoiler ?? false }

    /// Posizione in metri di gioco, se l'attributo `position` è presente (es. heists).
    public var position: GameCoordinate? {
        guard let p = attributes["position"]?.object, let x = p["x"]?.number, let y = p["y"]?.number else { return nil }
        return GameCoordinate(x: x, y: y)
    }

    public var provenance: Provenance {
        Provenance(sourceID: "vice-city-app", url: url, attribution: "Data: vice-city.app")
    }
}

public struct VCPage: Sendable {
    public var entries: [VCEntry]
    public var skipped: Int
    public var total: Int?
    public var nextCursor: String?
}

private struct Skip: Decodable {}
private struct VCLossy: Decodable {
    var items: [VCEntry] = []
    var skipped = 0
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        while !c.isAtEnd {
            do { items.append(try c.decode(VCEntry.self)) } catch { skipped += 1; _ = try? c.decode(Skip.self) }
        }
    }
}
private struct VCEnvelope: Decodable {
    struct Meta: Decodable { var total: Int? }
    struct Links: Decodable { var nextCursor: String? }
    var data: VCLossy
    var meta: Meta?
    var links: Links?
}

public enum ViceCityParser {
    public static func parsePage(_ data: Data) throws -> VCPage {
        guard !data.isEmpty else { throw ParseError.emptyPayload }
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        let env = try d.decode(VCEnvelope.self, from: data)
        return VCPage(entries: env.data.items, skipped: env.data.skipped, total: env.meta?.total, nextCursor: env.links?.nextCursor)
    }
}

/// Collezioni di vice-city.app utili all'app (nomi verificati con /types, 4 dic 2026).
public enum ViceCityCollection: String, CaseIterable, Sendable {
    case outfits, clothingStores = "clothing-stores", secrets, heists, codes, fences
    case properties, vehicles, standoutVehicles = "standout-vehicles", activities, collectibles

    public var title: String {
        switch self {
        case .outfits: return "Outfit"
        case .clothingStores: return "Negozi di abbigliamento"
        case .secrets: return "Segreti ed easter egg"
        case .heists: return "Rapine e colpi"
        case .codes: return "Codici"
        case .fences: return "Ricettatori"
        case .properties: return "Proprietà"
        case .vehicles: return "Veicoli (vice-city.app)"
        case .standoutVehicles: return "Veicoli speciali"
        case .activities: return "Attività"
        case .collectibles: return "Collezionabili"
        }
    }

    /// Ordine di sincronizzazione: prima ciò che è piccolo e manca altrove.
    public static let syncOrder: [ViceCityCollection] = [.outfits, .clothingStores, .heists, .codes, .fences, .secrets, .properties, .activities, .collectibles]
}

/// Stato salvato per collezione: voci scaricate finora e cursore per riprendere.
public struct VCCollectionState: Codable, Sendable {
    public var entries: [VCEntry] = []
    public var nextCursor: String?
    public var complete = false
    public var total: Int?
    public var updatedAt: Date?
}

public protocol VCStateStore: Sendable {
    func load(_ c: ViceCityCollection) -> VCCollectionState
    func save(_ s: VCCollectionState, for c: ViceCityCollection)
}

public struct FileVCStateStore: VCStateStore {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }
    private func file(_ c: ViceCityCollection) -> URL { directory.appendingPathComponent("vc-\(c.rawValue).json") }

    public func load(_ c: ViceCityCollection) -> VCCollectionState {
        guard let d = try? Data(contentsOf: file(c)), let s = try? JSONDecoder().decode(VCCollectionState.self, from: d) else { return VCCollectionState() }
        return s
    }

    public func save(_ s: VCCollectionState, for c: ViceCityCollection) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if let d = try? JSONEncoder().encode(s) { try? d.write(to: file(c), options: .atomic) }
    }
}

public struct VCSyncReport: Sendable, Equatable {
    public var requests = 0
    public var newEntries = 0
    public var stoppedBy: String?      // "quota", "chiave non valida", "errore: ..."
}

/// Sincronizza le collezioni a piccoli passi rispettando la quota giornaliera della chiave.
public actor ViceCitySync {
    private let transport: HTTPTransport
    private let store: VCStateStore
    private let base = URL(string: "https://vice-city.app/api/v1")!
    private let now: @Sendable () -> Date

    public init(transport: HTTPTransport = URLSessionTransport(), store: VCStateStore, now: @escaping @Sendable () -> Date = { Date() }) {
        self.transport = transport; self.store = store; self.now = now
    }

    public func state(_ c: ViceCityCollection) -> VCCollectionState { store.load(c) }

    /// Esegue al massimo `maxRequests` richieste, fermandosi se la quota (RateLimit-Remaining) è esaurita.
    public func sync(apiKey: String, collections: [ViceCityCollection] = ViceCityCollection.syncOrder, maxRequests: Int = 5,
                     refreshAfter: TimeInterval = 7 * 86_400) async -> VCSyncReport {
        var report = VCSyncReport()
        for c in collections {
            var st = store.load(c)
            // collezione completa e recente: niente richieste
            if st.complete, let t = st.updatedAt, now().timeIntervalSince(t) < refreshAfter { continue }
            if st.complete { st = VCCollectionState() }   // rinfresco completo (le voci vecchie restano finché non arriva il nuovo set)
            while !st.complete {
                guard report.requests < maxRequests else { report.stoppedBy = "quota"; return report }
                var comps = URLComponents(url: base.appendingPathComponent(c.rawValue), resolvingAgainstBaseURL: false)!
                comps.queryItems = [.init(name: "lang", value: "en"), .init(name: "limit", value: "25")]
                if let cur = st.nextCursor { comps.queryItems?.append(.init(name: "cursor", value: cur)) }
                report.requests += 1
                do {
                    let r = try await transport.get(comps.url!, headers: ["x-api-key": apiKey, "Accept": "application/json"], timeout: 25)
                    switch r.status {
                    case 200:
                        let page = try ViceCityParser.parsePage(r.data)
                        let known = Set(st.entries.map(\.id))
                        let fresh = page.entries.filter { !known.contains($0.id) }
                        st.entries.append(contentsOf: fresh)
                        report.newEntries += fresh.count
                        st.total = page.total ?? st.total
                        st.nextCursor = page.nextCursor
                        st.complete = page.nextCursor == nil
                        st.updatedAt = now()
                        store.save(st, for: c)
                        if let rem = r.headers["ratelimit-remaining"].flatMap(Int.init), rem <= 0 {
                            report.stoppedBy = "quota"; return report
                        }
                    case 401, 403:
                        report.stoppedBy = "chiave non valida"; return report
                    case 429:
                        report.stoppedBy = "quota"; return report
                    default:
                        report.stoppedBy = "errore: HTTP \(r.status)"; return report
                    }
                } catch {
                    report.stoppedBy = "errore: \(error.localizedDescription)"; return report
                }
            }
        }
        return report
    }
}
