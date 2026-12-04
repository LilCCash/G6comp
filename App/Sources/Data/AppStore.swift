import Foundation
import Observation
import SwiftUI
import ViceCityKit

enum AppTab: Hashable { case home, map, garage, characters, explore, database }

/// Richiesta di mostrare qualcosa sulla mappa (collega schede, negozi e categorie alla mappa).
struct MapRequest: Equatable {
    let id = UUID()
    var categories: [String]
    var placeID: String?
}

@MainActor @Observable
final class AppStore {
    // Dati normalizzati
    private(set) var vehicles: [Vehicle] = []
    private(set) var weapons: [Weapon] = []
    private(set) var missions: [Mission] = []
    private(set) var cheats: [Cheat] = []
    private(set) var trophies: [Trophy] = []
    private(set) var challenges: [Challenge] = []
    private(set) var places: [MapPlace] = []
    private(set) var categories: [MapCategory] = []
    private(set) var searchIndex = SearchIndex(documents: [])

    // Stato
    private(set) var statuses: [String: DatasetStatus] = [:]
    private(set) var outcomes: [String: String] = [:]
    private(set) var recentChanges: [String] = []
    private(set) var isRefreshing = false
    var selectedTab: AppTab = .home
    var mapRequest: MapRequest?

    // Preferenze (UserDefaults)
    var showSpoilers: Bool { didSet { defaults.set(showSpoilers, forKey: "showSpoilers") } }
    var enabledSources: Set<String> { didSet { defaults.set(Array(enabledSources), forKey: "enabledSources") } }
    var enabledCategories: Set<String> { didSet { defaults.set(Array(enabledCategories), forKey: "enabledCategories") } }
    var recentSearches: [String] { didSet { defaults.set(recentSearches, forKey: "recentSearches") } }

    private let defaults = UserDefaults.standard
    private let manager: SourceManager

    init() {
        let dir = (FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                   ?? FileManager.default.temporaryDirectory).appendingPathComponent("Datasets", isDirectory: true)
        manager = SourceManager(store: FileDatasetStore(directory: dir))
        showSpoilers = UserDefaults.standard.bool(forKey: "showSpoilers")
        enabledSources = Set(UserDefaults.standard.stringArray(forKey: "enabledSources")
                             ?? SourceCatalog.sources.filter(\.enabledByDefault).map(\.id))
        enabledCategories = Set(UserDefaults.standard.stringArray(forKey: "enabledCategories")
                                ?? ["safes", "banks", "mod-shops", "barbers", "tattoos", "easter-eggs", "garages"])
        recentSearches = UserDefaults.standard.stringArray(forKey: "recentSearches") ?? []
    }

    // MARK: Caricamento

    /// Avvio: prima la cache locale (funziona offline), poi aggiornamento in background.
    func start() async {
        await loadAll(force: false, cacheOnly: true)
        await loadAll(force: false, cacheOnly: false)
    }

    func refreshNow() async {
        await loadAll(force: true, cacheOnly: false)
    }

    private func activeDatasets() -> [DatasetDescriptor] {
        SourceCatalog.datasets.filter { enabledSources.contains($0.sourceID) }
    }

    private func loadAll(force: Bool, cacheOnly: Bool) async {
        guard !isRefreshing else { return }
        isRefreshing = !cacheOnly
        defer { isRefreshing = false }
        let datasets = activeDatasets()
        let manager = self.manager

        // Richieste in parallelo; il manager rispetta gli intervalli minimi e coalesce le richieste.
        let results = await withTaskGroup(of: (String, LoadResult?).self) { group in
            for ds in datasets {
                group.addTask { (ds.id, cacheOnly ? await manager.cached(ds) : await manager.load(ds, force: force)) }
            }
            var out: [String: LoadResult] = [:]
            for await (id, r) in group { if let r { out[id] = r } }
            return out
        }
        for (id, r) in results {
            statuses[id] = r.status
            if !cacheOnly { outcomes[id] = Self.describe(r.outcome) }
        }

        let oldVehicles = vehicles, oldPlaces = places, oldMissions = missions
        let parsed = await Task.detached(priority: .userInitiated) { Self.parseAll(results) }.value
        if let v = parsed.vehicles { vehicles = v }
        if let v = parsed.weapons { weapons = v }
        if let v = parsed.missions { missions = v }
        if let v = parsed.cheats { cheats = v }
        if let v = parsed.trophies { trophies = v }
        if let v = parsed.challenges { challenges = v }
        if let v = parsed.places { places = v }
        if let v = parsed.categories { categories = v }
        searchIndex = parsed.index ?? searchIndex

        var changes: [String] = []
        func note<T: Identifiable & Equatable>(_ label: String, _ old: [T], _ new: [T]) where T.ID: Sendable {
            guard !old.isEmpty else { return }
            let cs = ChangeSet<T.ID>.compute(old: old, new: new)
            if !cs.isEmpty { changes.append("\(label): +\(cs.added.count) nuovi, \(cs.changed.count) modificati, \(cs.removed.count) rimossi") }
        }
        note("Veicoli", oldVehicles, vehicles)
        note("Luoghi", oldPlaces, places)
        note("Missioni", oldMissions, missions)
        if !changes.isEmpty { recentChanges = changes }
    }

    private static func describe(_ o: LoadResult.Outcome) -> String {
        switch o {
        case .downloaded: return "Aggiornato"
        case .notModified: return "Già aggiornato"
        case .cacheFresh: return "Cache recente"
        case .offlineCache(let e): return "Offline, uso la cache (\(e))"
        case .failed(let e): return "Errore: \(e)"
        }
    }

    // MARK: Parsing (fuori dal main actor)

    private struct Parsed: Sendable {
        var vehicles: [Vehicle]?; var weapons: [Weapon]?; var missions: [Mission]?
        var cheats: [Cheat]?; var trophies: [Trophy]?; var challenges: [Challenge]?
        var places: [MapPlace]?; var categories: [MapCategory]?
        var index: SearchIndex?
    }

    private nonisolated static func parseAll(_ r: [String: LoadResult]) -> Parsed {
        func town<T: Decodable & Sendable>(_ id: String, _ t: T.Type) -> [T]? {
            guard let d = r[id]?.data else { return nil }
            return try? GTATownParser.parse(t, from: d).items
        }
        var p = Parsed()
        p.vehicles = town("gtatown.vehicles", Vehicle.self)
        p.weapons = town("gtatown.weapons", Weapon.self)
        p.missions = town("gtatown.missions", Mission.self)?.sorted { ($0.order ?? .max) < ($1.order ?? .max) }
        p.cheats = town("gtatown.cheats", Cheat.self)
        p.trophies = town("gtatown.trophies", Trophy.self)
        p.challenges = town("gtatown.challenges", Challenge.self)
        p.categories = r["gta6help.categories"]?.data.flatMap { try? GTA6HelpParser.parseCategories(from: $0).items }

        var all: [MapPlace] = []
        var anyPlaces = false
        if let d = r["gta6help.places"]?.data, let items = try? GTA6HelpParser.parsePlaces(from: d).items {
            all += items; anyPlaces = true
        }
        for id in ["gtatown.locations", "gtatown.collectibles"] {
            if let d = r[id]?.data, let items = try? GTATownParser.parseMapPlaces(from: d, group: "GTA Town").items {
                all += items; anyPlaces = true
            }
        }
        if anyPlaces { p.places = PlaceDeduper.merge(all) }

        var docs: [SearchDocument] = []
        docs += (p.vehicles ?? []).map(SearchDocuments.vehicle)
        docs += (p.weapons ?? []).map(SearchDocuments.weapon)
        docs += (p.missions ?? []).map(SearchDocuments.mission)
        docs += (p.cheats ?? []).map(SearchDocuments.cheat)
        docs += (p.trophies ?? []).map(SearchDocuments.trophy)
        docs += (p.challenges ?? []).map(SearchDocuments.challenge)
        docs += (p.places ?? []).map(SearchDocuments.place)
        if !docs.isEmpty { p.index = SearchIndex(documents: docs) }
        return p
    }

    // MARK: Navigazione incrociata

    func showOnMap(categories slugs: [String] = [], placeID: String? = nil) {
        enabledCategories.formUnion(slugs)
        mapRequest = MapRequest(categories: slugs, placeID: placeID)
        selectedTab = .map
    }

    func place(_ id: String) -> MapPlace? { places.first { $0.id == id } }

    func places(inCategories slugs: Set<String>) -> [MapPlace] { places.filter { slugs.contains($0.categorySlug) } }

    var lastUpdate: Date? { statuses.values.compactMap(\.lastSuccess).max() }

    func rememberSearch(_ q: String) {
        let t = q.trimmingCharacters(in: .whitespaces)
        guard t.count >= 2 else { return }
        recentSearches = Array(([t] + recentSearches.filter { $0.caseInsensitiveCompare(t) != .orderedSame }).prefix(8))
    }
}
