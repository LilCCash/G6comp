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
    /// Header `Accept` della richiesta (le pagine HTML pubbliche non vanno richieste come JSON).
    public var accept: String = "application/json"

    public init(id: String, sourceID: String, url: URL, minRefreshInterval: TimeInterval, accept: String = "application/json") {
        self.id = id; self.sourceID = sourceID; self.url = url; self.minRefreshInterval = minRefreshInterval; self.accept = accept
    }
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
            id: "gta6help-pages", name: "GTA6Help (abbigliamento, segreti, soldi)", homepage: "https://gta6help.com/clothing/",
            access: .publicJSON,
            licence: "Pagina pubblica consentita da robots.txt; i testi del sito restano dell'autore. Si leggono solo dati fattuali (nome, tipo, prezzi, negozi) una volta ogni 7 giorni, con credito e link.",
            attribution: "Data: gta6help.com",
            categories: ["Abbigliamento Jason/Lucia", "Segreti", "Soldi"], enabledByDefault: true,
            notes: "Nessuna chiave. /clothing/ (1.467 capi) e gli indici /secrets/, /money/, /properties/: titolo, stato dichiarato e sintesi, poi link all'articolo. Spegnibile qui."),
        SourceDescriptor(
            id: "gtatown-style", name: "GTA Town (pagine: stile, garage, rapine, soldi)", homepage: "https://gtatown.com/appearance/hairstyles",
            access: .publicJSON,
            licence: "Pagine pubbliche consentite da robots.txt. La licenza dati di GTA Town elenca veicoli, armi, missioni, trofei, trucchi, sfide: queste pagine non vi sono comprese, quindi si leggono su richiesta, per uso personale, con credito \"Source: gtatown.com\" e link; le build sono di giocatori (credito all'autore).",
            attribution: GTATown.attribution,
            categories: ["Capelli", "Tatuaggi", "Parti veicolo", "Build", "Rapine", "Casseforti", "Soldi", "Missabili"], enabledByDefault: true,
            notes: "Nessuna chiave. Hair/tattoo: 1 richiesta ogni 7 giorni; rapine, casseforti, soldi, missabili: 1 pagina ciascuna ogni 3 giorni; parti: 1 pagina per veicolo aperto; guide e posizioni dall'API ufficiale su richiesta."),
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
            notes: "Chiave personale (header x-api-key) salvata in Keychain. Sincronizzazione incrementale: al massimo 5 richieste/giorno col piano gratuito (outfit, negozi, rapine, codici, ricettatori, segreti). Senza chiave la fonte resta inattiva."),
        SourceDescriptor(
            id: "gtadb", name: "gtadb.org (mappa e punti di riferimento)", homepage: "https://api.gtadb.org",
            access: .publicJSON,
            licence: "API sperimentale senza chiave né limiti dichiarati. Mappa tracciata a mano; faq.gtadb.org: riuso consentito, pubblico dominio salvo diversa indicazione. Dati landmark: CC BY 4.0.",
            attribution: "Map: gtadb.org · GTA VI Landmarks Data (CC BY 4.0), map.gtadb.org",
            categories: ["Mappa base", "Foto punti di riferimento"],
            enabledByDefault: true,
            notes: "Immagini mappa da api.gtadb.org/staticmap (scale 0,001–1,0 px/m) scaricate a richiesta; i tile diretti maps.gtadb.org rispondono 403 e non vengono usati. Foto e controparti reali da api.gtadb.org/landmarks."),
        SourceDescriptor(
            id: "gtabase", name: "GTABase", homepage: "https://www.gtabase.com/gta-6/map/",
            access: .linkOnly, licence: "Nessuna API o esportazione ufficiale. Solo collegamento.",
            attribution: "GTABase", categories: ["Mappa", "Rapine", "Collezionabili"], enabledByDefault: false,
            notes: "Verificato 4 dic 2026: nessun endpoint dati pubblico. Non si effettua scraping."),
        SourceDescriptor(
            id: "gta6intel", name: "GTA6Intel", homepage: "https://gta6intel.com/",
            access: .linkOnly, licence: "I termini vietano scraping; /api/ è escluso da robots.txt; nessuna API pubblica documentata.",
            attribution: "GTA6Intel", categories: ["Database", "Mappa"], enabledByDefault: false,
            notes: "Solo collegamento."),
        SourceDescriptor(
            id: "fullsweep", name: "FullSweep", homepage: "https://fullsweepmap.com/",
            access: .linkOnly, licence: "Nessuna API pubblica (le route /api rispondono not_found; l'API è un'offerta a pagamento).",
            attribution: "FullSweep", categories: ["Checklist", "Mappa"], enabledByDefault: false,
            notes: "Solo collegamento."),
        SourceDescriptor(
            id: "mapgenie", name: "MapGenie", homepage: "https://www.mapgenie.io/",
            access: .linkOnly, licence: "Ziff Davis vieta scraping, estrazione automatica e creazione di dataset (robots.txt).",
            attribution: "MapGenie", categories: ["Mappa"], enabledByDefault: false,
            notes: "Esclusa: solo collegamento esterno. Anche leonidatool.com (pagina vuota) e gta6map.com (dominio in vendita) non offrono dati.")
    ]

    private static func town(_ name: String) -> DatasetDescriptor {
        DatasetDescriptor(
            id: "gtatown.\(name)", sourceID: name == "locations" || name == "collectibles" ? "gtatown-map" : "gtatown",
            url: URL(string: "https://gtatown.com/creators/data/\(name).json")!, minRefreshInterval: day)
    }

    public static let datasets: [DatasetDescriptor] = [
        town("vehicles"), town("weapons"), town("missions"), town("cheats"), town("trophies"), town("challenges"),
        town("locations"), town("collectibles"),
        DatasetDescriptor(id: "gta6help.clothing", sourceID: "gta6help-pages", url: GTA6HelpClothing.indexURL,
                          minRefreshInterval: 7 * day, accept: "text/html"),
        DatasetDescriptor(id: "gtatown.hair", sourceID: "gtatown-style", url: GTATownBeauty.hairURL,
                          minRefreshInterval: 7 * day, accept: "text/html"),
        DatasetDescriptor(id: "gtatown.tattoos", sourceID: "gtatown-style", url: GTATownBeauty.tattooURL,
                          minRefreshInterval: 7 * day, accept: "text/html"),
        GTATownGarage.buildsIndex,
        GTATownStory.moneyDataset, GTATownStory.missablesDataset, GTATownStory.robberiesDataset, GTATownStory.safeCodesDataset,
        GTA6HelpHub.dataset(section: "secrets")!, GTA6HelpHub.dataset(section: "money")!, GTA6HelpHub.dataset(section: "properties")!,
        DatasetDescriptor(id: "gta6help.places", sourceID: "gta6help-map",
                          url: URL(string: "https://gta6help.com/map/data/places.json")!, minRefreshInterval: day),
        DatasetDescriptor(id: "gta6help.categories", sourceID: "gta6help-map",
                          url: URL(string: "https://gta6help.com/map/data/categories.json")!, minRefreshInterval: day)
    ]

    public static func dataset(_ id: String) -> DatasetDescriptor? { datasets.first { $0.id == id } }
}
