import Foundation

public enum AccessMethod: String, Codable, Sendable {
    case publicJSON      // file JSON statici, nessuna chiave
    case apiKey          // API con chiave (da Keychain)
    case linkOnly        // nessuna esportazione consentita: solo collegamento
}

public struct SourceDescriptor: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var name: String
    public var homepage: String
    public var access: AccessMethod
    public var licence: String
    public var attribution: String
    public var categories: [String]
    /// Se false la fonte resta spenta finché l'utente non la abilita (licenza ambigua o chiave richiesta).
    public var enabledByDefault: Bool
    public var notes: String?
}

public struct DatasetDescriptor: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var sourceID: String
    public var url: URL
    /// Intervallo minimo tra due richieste di rete per questo dataset.
    public var minRefreshInterval: TimeInterval
}

/// Elenco delle fonti realmente verificate (4 dic 2026). Non aggiungere endpoint non verificati.
public enum SourceCatalog {
    private static let day: TimeInterval = 86_400

    public static let sources: [SourceDescriptor] = [
        SourceDescriptor(
            id: "gtatown", name: "GTA Town", homepage: "https://gtatown.com/creators/data",
            access: .publicJSON,
            licence: "App: gratis con credito \"Source: gtatown.com\". Siti web: licenza dati con link per record. Vietati: rivendita, dataset autonomo, training AI.",
            attribution: GTATown.attribution,
            categories: ["Veicoli", "Armi", "Missioni", "Trofei", "Trucchi", "Sfide"],
            enabledByDefault: true,
            notes: "Nessuna chiave. Il campo spoiler va rispettato. Sincronizzare almeno ogni 30 giorni."),
        SourceDescriptor(
            id: "gtatown-map", name: "GTA Town (mappa community)", homepage: "https://gtatown.com/creators/data",
            access: .publicJSON,
            licence: "Dati compilati da mappe community, non licenziati da GTA Town: credito alle fonti di ogni riga.",
            attribution: "Compiled by gtatown.com from community maps",
            categories: ["Luoghi", "Collezionabili", "Segreti"],
            enabledByDefault: false,
            notes: "Disattivata di default finché la licenza per le app non è chiarita. Coordinate in pixel-mappa (map_x/map_y)."),
        SourceDescriptor(
            id: "gta6help-map", name: "GTA6Help Map Data", homepage: "https://gta6help.com/map/data/",
            access: .publicJSON,
            licence: "Riutilizzo con credito alle sorgenti: GTAVIMap (jeanropke), gtadb.org (CC BY 4.0), GTA6Help.",
            attribution: "Map data: GTA6Help (https://gta6help.com/map/data/); GTAVIMap by jeanropke; GTA VI Landmarks Data (CC BY 4.0), map.gtadb.org",
            categories: ["Mappa", "Collezionabili", "Negozi", "Attività", "Landmark"],
            enabledByDefault: true,
            notes: "Nessuna chiave, CORS aperto. Coordinate in metri di gioco. Solo nomi, categorie e posizioni."),
        SourceDescriptor(
            id: "vice-city-app", name: "vice-city.app API", homepage: "https://vice-city.app/developers",
            access: .apiKey,
            licence: "Piano gratuito: 5 richieste/giorno, 25 risultati per pagina, senza mappa GeoJSON né export. Uso commerciale solo piano Developer.",
            attribution: "Data: vice-city.app",
            categories: ["Veicoli", "Armi", "Personaggi", "Outfit", "Segreti"],
            enabledByDefault: false,
            notes: "Richiede chiave personale (header x-api-key) da salvare in Keychain. Non integrata finora: il piano gratuito non basta per sincronizzare cataloghi.")
    ]

    private static func town(_ name: String) -> DatasetDescriptor {
        DatasetDescriptor(
            id: "gtatown.\(name)", sourceID: name == "locations" || name == "collectibles" ? "gtatown-map" : "gtatown",
            url: URL(string: "https://gtatown.com/creators/data/\(name).json")!, minRefreshInterval: day)
    }

    public static let datasets: [DatasetDescriptor] = [
        town("vehicles"), town("weapons"), town("missions"), town("cheats"), town("trophies"), town("challenges"),
        town("locations"), town("collectibles"),
        DatasetDescriptor(id: "gta6help.places", sourceID: "gta6help-map",
                          url: URL(string: "https://gta6help.com/map/data/places.json")!, minRefreshInterval: day),
        DatasetDescriptor(id: "gta6help.categories", sourceID: "gta6help-map",
                          url: URL(string: "https://gta6help.com/map/data/categories.json")!, minRefreshInterval: day)
    ]

    public static func dataset(_ id: String) -> DatasetDescriptor? { datasets.first { $0.id == id } }
}
