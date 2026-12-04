import Foundation
import Observation
import SwiftUI
import ViceCityKit

enum AppTab: Hashable { case home, map, garage, characters, explore }

/// Richiesta di mostrare qualcosa sulla mappa (collega schede, negozi e categorie alla mappa).
struct MapRequest: Equatable {
    let id = UUID()
    var categories: [String] = []
    var placeID: String?
    var focus: GameCoordinate?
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
    private(set) var clothing: [ClothingItem] = []
    private(set) var beauty: [BeautyItem] = []
    private(set) var builds: [BuildSummary] = []
    private(set) var hub: [String: [HubArticle]] = [:]
    private(set) var money: [MoneyMethod] = []
    private(set) var missables: [Missable] = []
    private(set) var robberies: RobberyIndex?
    private(set) var safeCodes: [SafeCode] = []
    private(set) var pinning = false
    private var pinned: [MapPlace] = []
    private var pinnedCategories: [MapCategory] = []
    private(set) var searchIndex = SearchIndex(documents: [])
    private var baseDocs: [SearchDocument] = []

    // vice-city.app (richiede chiave personale)
    private(set) var vcEntries: [ViceCityCollection: [VCEntry]] = [:]
    private(set) var vcStates: [ViceCityCollection: VCCollectionState] = [:]
    private(set) var vcMessage: String?
    private(set) var vcSyncing = false
    private(set) var hasViceCityKey = false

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
    private let vcStore: FileVCStateStore
    private let vcSync: ViceCitySync
    /// Immagini e tile della mappa: scaricati su richiesta, mai inclusi nell'app.
    let images: ResourceCache
    let tiles: TileLoader
    private static let keyAccount = "vicecity-api-key"

    init() {
        let fm = FileManager.default
        let support = (fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory)
        let caches = (fm.urls(for: .cachesDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory)
        manager = SourceManager(store: FileDatasetStore(directory: support.appendingPathComponent("Datasets", isDirectory: true)))
        let store = FileVCStateStore(directory: support.appendingPathComponent("ViceCity", isDirectory: true))
        vcStore = store
        vcSync = ViceCitySync(store: store)
        let imageCache = ResourceCache(directory: caches.appendingPathComponent("Images", isDirectory: true))
        images = imageCache
        tiles = TileLoader(cache: imageCache)
        showSpoilers = UserDefaults.standard.bool(forKey: "showSpoilers")
        // Le fonti aggiunte dopo il primo avvio si attivano da sole se sono "acceso di default" (una volta sola).
        var enabled = Set(UserDefaults.standard.stringArray(forKey: "enabledSources")
                          ?? SourceCatalog.sources.filter(\.enabledByDefault).map(\.id))
        let known = Set(UserDefaults.standard.stringArray(forKey: "knownSources") ?? [])
        if UserDefaults.standard.object(forKey: "enabledSources") != nil {
            for src in SourceCatalog.sources where src.enabledByDefault && !known.contains(src.id) { enabled.insert(src.id) }
        }
        UserDefaults.standard.set(SourceCatalog.sources.map(\.id), forKey: "knownSources")
        enabledSources = enabled
        enabledCategories = Set(UserDefaults.standard.stringArray(forKey: "enabledCategories")
                                ?? ["safes", "banks", "mod-shops", "barbers", "tattoos", "easter-eggs", "garages"])
        recentSearches = UserDefaults.standard.stringArray(forKey: "recentSearches") ?? []
        hasViceCityKey = Keychain.get(Self.keyAccount) != nil
    }

    // MARK: Caricamento

    /// Avvio: prima la cache locale (funziona offline), poi aggiornamento in background.
    func start() async {
        reloadViceCity()
        await loadAll(force: false, cacheOnly: true)
        await loadAll(force: false, cacheOnly: false)
        if hasViceCityKey { await syncViceCity() }
    }

    func refreshNow() async {
        await loadAll(force: true, cacheOnly: false)
        if hasViceCityKey { await syncViceCity() }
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
                // Le pagine HTML rispettano sempre l'intervallo minimo, anche con "Aggiorna ora".
                let forced = force && ds.accept == "application/json"
                group.addTask { (ds.id, cacheOnly ? await manager.cached(ds) : await manager.load(ds, force: forced)) }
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
        if let v = parsed.places { places = v + pinned }
        if let v = parsed.categories { categories = v + pinnedCategories.filter { c in !v.contains { $0.slug == c.slug } } }
        if let v = parsed.clothing { clothing = v }
        if let v = parsed.beauty { beauty = v }
        if let v = parsed.builds { builds = v }
        for (k, v) in parsed.hub { hub[k] = v }
        if let v = parsed.money { money = v }
        if let v = parsed.missables { missables = v }
        if let v = parsed.robberies { robberies = v }
        if let v = parsed.safeCodes { safeCodes = v }
        if let d = parsed.docs { baseDocs = d; await rebuildIndex() }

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

    private func rebuildIndex() async {
        var docs = baseDocs
        for (c, list) in vcEntries { docs += list.map { SearchDocuments.entry($0, collection: c) } }
        let all = docs
        searchIndex = await Task.detached(priority: .userInitiated) { SearchIndex(documents: all) }.value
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
        var clothing: [ClothingItem]?; var beauty: [BeautyItem]?; var builds: [BuildSummary]?
        var hub: [String: [HubArticle]] = [:]
        var money: [MoneyMethod]?; var missables: [Missable]?; var robberies: RobberyIndex?; var safeCodes: [SafeCode]?
        var docs: [SearchDocument]?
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

        p.clothing = r["gta6help.clothing"]?.data.flatMap { try? GTA6HelpClothing.parse(html: $0).items }
        var beautyAll: [BeautyItem] = []
        var anyBeauty = false
        for id in ["gtatown.hair", "gtatown.tattoos"] {
            if let d = r[id]?.data, let items = try? GTATownBeauty.parse(html: d).items { beautyAll += items; anyBeauty = true }
        }
        if anyBeauty { p.beauty = beautyAll }
        p.builds = r[GTATownGarage.buildsIndex.id]?.data.flatMap { try? GTATownGarage.parseBuilds(html: $0).items }

        p.money = r[GTATownStory.moneyDataset.id]?.data.flatMap { try? GTATownStory.parseMoney(html: $0).items }
        p.missables = r[GTATownStory.missablesDataset.id]?.data.flatMap { try? GTATownStory.parseMissables(html: $0).items }
        p.robberies = r[GTATownStory.robberiesDataset.id]?.data.flatMap { try? GTATownStory.parseRobberies(html: $0) }
        p.safeCodes = r[GTATownStory.safeCodesDataset.id]?.data.flatMap { try? GTATownStory.parseSafeCodes(html: $0).items }
        for sec in GTA6HelpHub.sections {
            if let d = r["gta6help.hub.\(sec)"]?.data, let items = try? GTA6HelpHub.parse(html: d, section: sec).items { p.hub[sec] = items }
        }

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
        docs += (p.clothing ?? []).map(SearchDocuments.clothing)
        docs += (p.beauty ?? []).map(SearchDocuments.beauty)
        docs += p.hub.values.flatMap { $0 }.map(SearchDocuments.article)
        docs += (p.money ?? []).map(SearchDocuments.money)
        docs += (p.safeCodes ?? []).map(SearchDocuments.safe)
        if !docs.isEmpty { p.docs = docs }
        return p
    }

    // MARK: Dettagli su richiesta (scaricati quando si apre la scheda, poi in cache)

    func vehicleDetail(slug: String) async -> VehicleDetail? {
        guard let ds = GTATownDetails.vehicleDataset(slug: slug), let data = await manager.load(ds).data else { return nil }
        return try? GTATownDetails.parseVehicle(data)
    }

    func weaponDetail(slug: String) async -> WeaponDetail? {
        guard let ds = GTATownDetails.weaponDataset(slug: slug), let data = await manager.load(ds).data else { return nil }
        return try? GTATownDetails.parseWeapon(data)
    }

    /// Parti e prezzi del veicolo, scaricati dalla scheda GTA Town quando la si apre (cache 7 giorni).
    func vehicleCatalog(slug: String) async -> VehicleCatalog? {
        guard enabledSources.contains("gtatown-style"), let ds = GTATownGarage.vehiclePageDataset(slug: slug),
              let data = await manager.load(ds).data else { return nil }
        return try? GTATownGarage.parseCatalog(html: data)
    }

    func buildDetail(id: String) async -> BuildDetail? {
        guard enabledSources.contains("gtatown-style"), let ds = GTATownGarage.buildDataset(id: id),
              let data = await manager.load(ds).data else { return nil }
        return try? GTATownGarage.parseBuildDetail(html: data)
    }

    /// Guide dell'API ufficiale GTA Town (capitoli, rapine, soldi), in cache 7 giorni.
    func guide(topic: String) async -> GuideDoc? {
        guard enabledSources.contains("gtatown-style"), let ds = GTATownStory.guideDataset(topic: topic),
              let data = await manager.load(ds).data else { return nil }
        return try? GTATownStory.parseGuide(data)
    }

    /// Posizione di un luogo GTA Town (API ufficiale, cache 30 giorni).
    func townLocation(slug: String) async -> TownLocation? {
        guard let ds = GTATownStory.locationDataset(slug: slug), let data = await manager.load(ds).data else { return nil }
        return try? GTATownStory.parseLocation(data)
    }

    /// Risolve la posizione, la aggiunge ai luoghi della mappa (categoria propria) e restituisce l'id del luogo.
    @discardableResult
    func pinTownPlace(slug: String, name: String, category: MapCategory, note: String? = nil) async -> String? {
        guard let loc = await townLocation(slug: slug) else { return nil }
        let id = "gtatown-loc:\(slug)"
        if !places.contains(where: { $0.id == id }) {
            let place = MapPlace(
                id: id, name: name, categorySlug: category.slug, categoryName: category.name, group: category.group,
                coordinate: loc.coordinate, area: loc.area, note: note, trust: .community,
                provenance: [Provenance(sourceID: GTATown.sourceID, url: "https://gtatown.com/locations/\(slug)", attribution: GTATown.attribution)])
            pinned.append(place); places.append(place)
        }
        if !categories.contains(where: { $0.slug == category.slug }) { categories.append(category); pinnedCategories.append(category) }
        enabledCategories.insert(category.slug)
        return id
    }

    /// Mostra sulla mappa un luogo GTA Town (la prima volta serve la rete, poi è in cache).
    func showTownPlace(slug: String, name: String, category: MapCategory, note: String? = nil) async -> Bool {
        guard let id = await pinTownPlace(slug: slug, name: name, category: category, note: note) else { return false }
        showOnMap(placeID: id)
        return true
    }

    /// Risolve e mostra insieme tutti i luoghi indicati (a gruppi, per non sovraccaricare la rete).
    func showAllTownPlaces(_ items: [(slug: String, name: String, note: String?)], category: MapCategory) async -> Int {
        pinning = true; defer { pinning = false }
        var done = 0
        for batch in stride(from: 0, to: items.count, by: 6).map({ Array(items[$0..<min($0 + 6, items.count)]) }) {
            await withTaskGroup(of: Bool.self) { g in
                for i in batch { g.addTask { await self.pinTownPlace(slug: i.slug, name: i.name, category: category, note: i.note) != nil } }
                for await ok in g where ok { done += 1 }
            }
        }
        if done > 0 { showOnMap(categories: [category.slug]) }
        return done
    }

    func landmark(forPlaceID id: String) async -> LandmarkDetail? {
        guard let lid = GTADB.landmarkID(fromPlaceID: id), let ds = GTADB.landmarkDataset(id: lid),
              let data = await manager.load(ds).data else { return nil }
        return (try? GTADB.parseLandmark(data)) ?? nil
    }

    // MARK: vice-city.app

    var viceCityKeyIsSet: Bool { hasViceCityKey }

    func setViceCityKey(_ key: String?) {
        let trimmed = key?.trimmingCharacters(in: .whitespacesAndNewlines)
        Keychain.set(trimmed, for: Self.keyAccount)
        hasViceCityKey = !(trimmed ?? "").isEmpty
        vcMessage = hasViceCityKey ? "Chiave salvata nel Keychain." : "Chiave rimossa."
    }

    func reloadViceCity() {
        var entries: [ViceCityCollection: [VCEntry]] = [:]
        var states: [ViceCityCollection: VCCollectionState] = [:]
        for c in ViceCityCollection.syncOrder {
            let st = vcStore.load(c)
            states[c] = st
            if !st.entries.isEmpty { entries[c] = st.entries }
        }
        vcEntries = entries; vcStates = states
    }

    func syncViceCity() async {
        guard !vcSyncing, let key = Keychain.get(Self.keyAccount) else { return }
        vcSyncing = true
        defer { vcSyncing = false }
        let report = await vcSync.sync(apiKey: key)
        reloadViceCity()
        await rebuildIndex()
        switch report.stoppedBy {
        case nil: vcMessage = report.requests == 0 ? "Già aggiornato." : "Sincronizzazione completata (+\(report.newEntries) voci)."
        case "quota"?: vcMessage = "+\(report.newEntries) voci. Quota giornaliera esaurita: riprende domani."
        case let other?: vcMessage = "Interrotta: \(other)"
        }
    }

    func entries(_ c: ViceCityCollection) -> [VCEntry] { vcEntries[c] ?? [] }

    func entry(collection: String, slug: String) -> VCEntry? {
        guard let c = ViceCityCollection(rawValue: collection) else { return nil }
        return entries(c).first { $0.slug == slug }
    }

    // MARK: Navigazione incrociata

    func showOnMap(categories slugs: [String] = [], placeID: String? = nil, focus: GameCoordinate? = nil) {
        enabledCategories.formUnion(slugs)
        mapRequest = MapRequest(categories: slugs, placeID: placeID, focus: focus)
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
