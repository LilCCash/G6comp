import Foundation

/// Traduzioni italiane delle etichette strutturate delle fonti (categorie, classi, capitoli…).
/// I nomi propri (veicoli, armi, missioni, negozi) restano quelli del gioco. I testi lunghi si traducono
/// su richiesta con la traduzione di sistema (vedi `TranslatableText` nell'app): nessun servizio esterno.
public enum IT {
    public static let groups: [String: String] = [
        "Clothing and shoe stores": "Negozi di abiti e scarpe", "Collectibles": "Collezionabili", "Collectible cards": "Figurine collezionabili",
        "Stunts and races": "Acrobazie e gare", "Activities": "Attività", "Crime": "Crimine", "Food and drink": "Cibo e bevande",
        "Shops and services": "Negozi e servizi", "Cars and travel": "Auto e viaggi", "Landmarks": "Luoghi e edifici",
        "GTA Town": "GTA Town", "Soldi e rapine": "Soldi e rapine"
    ]

    public static let categories: [String: String] = [
        "casual-street": "Negozi casual e street", "sportswear": "Negozi sportivi", "formal": "Negozi eleganti",
        "souvenir-swimwear": "Souvenir e costumi", "thrift": "Negozi dell'usato", "footwear": "Negozi di scarpe",
        "meteorites": "Meteoriti", "cocaine-flamingos": "Fenicotteri di cocaina", "scoop-containers": "Container SCOOP",
        "doubloons": "Dobloni", "ahol-street-art": "Street art di Ahol", "murals": "Murales 1010", "underwater": "Scoperte subacquee",
        "waink-scans": "Scansioni WAiNK", "reading": "Riviste, libri e fumetti", "style-magazines": "Riviste di stile",
        "tattoo-magazines": "Riviste di tatuaggi", "luxury-watches": "Orologi di lusso", "book-swaps": "Scambio libri",
        "playlists": "Playlist uniche", "kenton-treasures": "Tesori di Kenton", "meditations": "Punti di meditazione",
        "cards-jack-of-hearts": "Ballerine Jack of Hearts", "cards-nine1nine": "Ballerine NINE1NINE", "cards-delights": "Ballerine Delights",
        "cards-hooker": "America's Next Top Hooker", "cards-ratface": "Le leggende di Ratface", "cards-eduni": "Ed Comics Universe",
        "cards-amhero": "Right Wing America's Hero", "cards-bywrestling": "Backyard Wrestling", "cards-clubfutbol": "Vice City Club de Futbol",
        "cards-flamingos": "Vice City Flamingos", "cards-manatees": "Vice City Manatees", "cards-narcos": "Vice City Narcos",
        "cards-penetrators": "Liberty City Penetrators", "cards-swingers": "Liberty City Swingers", "cards-wrath": "Liberty City Wrath",
        "cards-corkers": "Los Santos Corkers", "cards-panic": "Los Santos Panic", "cards-pounders": "Los Santos Pounders",
        "stunt-jumps": "Salti acrobatici", "under-the-bridge": "Sotto i ponti", "knife-flights": "Voli radenti", "base-jumps": "Salti BASE",
        "drone-races": "Gare di droni Top Fun", "races": "Gare", "race-challenges": "Sfide di gara",
        "random-events": "Eventi casuali", "basketball": "Canestri", "pool": "Tavoli da biliardo", "arcade": "Cabinati arcade",
        "fishing": "Punti di pesca", "shooting-ranges": "Poligoni di tiro", "gyms": "Palestre", "golf": "Campi da golf",
        "mini-golf": "Minigolf", "easter-eggs": "Easter egg e misteri", "car-meets": "Raduni di auto",
        "safes": "Casseforti", "towable-atms": "ATM rimorchiabili", "banks": "Banche", "jewelry-stores": "Gioiellerie",
        "payday-loans": "Prestiti rapidi", "illegal-operations": "Attività illegali", "criminal-compounds": "Covi criminali",
        "contacts": "Contatti", "pawn-shops": "Banchi dei pegni",
        "bars-clubs": "Bar e locali", "cafes": "Caffè e asporto", "fast-food": "Fast food", "street-food": "Cibo di strada e chioschi",
        "convenience-stores": "Minimarket", "liquor-stores": "Enoteche e liquori", "electronics": "Negozi di elettronica",
        "gun-stores": "Armerie", "barbers": "Parrucchieri e bellezza", "tattoos": "Studi di tatuaggi", "atms": "ATM",
        "gas-stations": "Distributori", "ev-chargers": "Colonnine elettriche", "mod-shops": "Officine di modifica",
        "pay-n-spray": "Pay 'n' Spray", "car-washes": "Autolavaggi", "garages": "Garage", "standout-vehicles": "Veicoli speciali",
        "contact-cars": "Auto per Randy, Moses e Wyman", "train-stations": "Stazioni ferroviarie", "ferry-terminals": "Terminal dei traghetti",
        "bus-stops": "Fermate dell'autobus",
        "landmark-real": "Luoghi ispirati alla realtà", "landmark-named": "Edifici con nome", "airports": "Aeroporti", "marinas": "Porticcioli",
        "public-services": "Polizia, ospedali e prigioni", "safehouses": "Rifugi", "sights": "Panorami e attrazioni",
        "landmark-unnamed": "Edifici senza nome",
        "gtatown-safe-codes": "Casseforti con codice (GTA Town)", "gtatown-robberies": "Rapine (GTA Town)"
    ]

    public static func group(_ g: String) -> String { groups[g] ?? g }
    public static func category(slug: String, fallback: String) -> String { categories[slug] ?? fallback }

    private static let standout: [String: String] = [
        "Leonida Man": "Uomo di Leonida", "Retro": "Retrò", "Ultra-Luxe": "Ultra-lusso", "Fine Art": "Belle arti", "Street Racer": "Pirata della strada",
        "All-Terrain": "Tuttoterreno", "Girlypop": "Girlypop", "Blinged Up": "Pieno di bling", "Ripped & Shredded": "Scolpito e a pezzi",
        "Patriot": "Patriota", "Race Bikes": "Moto da corsa", "Swamp Style": "Stile palude", "Hot Rods": "Hot rod", "Clout Chaser": "Cacciatore di fama",
        "DriveShaft Famous": "Famoso su DriveShaft", "Stock Car": "Stock car", "Chopper": "Chopper", "Demolition Derby": "Demolition derby",
        "Pedal Power": "A forza di pedali", "Topper": "Con tettuccio", "Mudder": "Fangoso", "Law & Order": "Legge e ordine"
    ]
    private static let vehicleClasses: [String: String] = [
        "Sedans": "Berline", "Bikes": "Moto", "Watercraft": "Natanti", "Muscle Cars": "Muscle car", "SUVs": "SUV", "Coupes": "Coupé",
        "Pickups": "Pickup", "Aircraft": "Aerei", "Vans": "Furgoni", "Sports Cars": "Auto sportive", "Trucks": "Camion", "Supercars": "Supercar",
        "Utility Vehicles": "Veicoli di servizio", "Off-Road Vehicles": "Fuoristrada", "Military Vehicles": "Veicoli militari",
        "Emergency Vehicles": "Veicoli di emergenza", "Industrial Vehicles": "Veicoli industriali", "Transport Vehicles": "Veicoli da trasporto",
        "Compacts": "Utilitarie", "Convertibles": "Cabrio", "Classics": "Classiche", "Motorcycles": "Moto", "Boats": "Barche",
        "Helicopters": "Elicotteri", "Planes": "Aerei", "Bicycles": "Biciclette", "Hatchbacks": "Berlinette", "Wagons": "Station wagon"
    ]
    public static func vehicleClass(_ c: String) -> String {
        if c.hasPrefix("Standout: ") { let k = String(c.dropFirst(10)); return "Speciali: " + (standout[k] ?? k) }
        return vehicleClasses[c] ?? c
    }

    private static let vehicleTypes = ["car": "Auto", "truck": "Camion", "motorcycle": "Moto", "boat": "Barca", "other": "Altro", "plane": "Aereo",
                                       "bicycle": "Bicicletta", "helicopter": "Elicottero", "military": "Militare"]
    public static func vehicleType(_ t: String) -> String { vehicleTypes[t.lowercased()] ?? t.capitalized }

    public static func drivetrain(_ d: String) -> String {
        switch d.uppercased() { case "RWD": "Trazione posteriore (RWD)"; case "FWD": "Trazione anteriore (FWD)"; case "AWD": "Trazione integrale (AWD)"; default: d }
    }

    private static let weaponClasses = [
        "Pistol": "Pistole", "Shotgun": "Fucili a pompa", "SMG": "Mitragliette", "Melee": "Corpo a corpo", "Assault Rifle": "Fucili d'assalto",
        "Sniper": "Fucili di precisione", "Revolver": "Revolver", "Tactical Rifle": "Fucili tattici", "Machine Gun": "Mitragliatrici",
        "Throwable": "Lanciabili", "Small Game Rifle": "Carabine da caccia", "Launcher": "Lanciarazzi", "Stun Gun": "Taser"
    ]
    public static func weaponClass(_ c: String) -> String { weaponClasses[c] ?? c }

    private static let cheatCategories = ["vehicles": "Veicoli", "fun": "Divertimento", "weapons": "Armi", "player": "Personaggio", "world": "Mondo"]
    public static func cheatCategory(_ c: String) -> String { cheatCategories[c.lowercased()] ?? c.capitalized }

    private static let challengeCategories = ["combat": "Combattimento", "criminal": "Crimine", "exploration": "Esplorazione", "fitness": "Fitness",
                                              "shopping": "Shopping", "sports": "Sport", "survival": "Sopravvivenza", "vehicle": "Veicoli"]
    public static func challengeCategory(_ c: String) -> String { challengeCategories[c.lowercased()] ?? c.capitalized }

    private static let grades = ["bronze": "Bronzo", "silver": "Argento", "gold": "Oro", "platinum": "Platino"]
    public static func trophyGrade(_ g: String) -> String { grades[g.lowercased()] ?? g.capitalized }

    /// "Chapter 3: Tits Ass Drug Money (story task)" → "Capitolo 3: Tits Ass Drug Money (attività di storia)".
    public static func chapter(_ s: String) -> String {
        var t = s
        for (a, b) in [("Side: any chapter", "Secondaria: qualsiasi capitolo"), ("Side: Chapter", "Secondaria: Capitolo"), ("Chapter", "Capitolo"),
                       ("any chapter", "qualsiasi capitolo"), ("(story task)", "(attività di storia)"), ("After the story", "Dopo la storia"),
                       ("Story: ", "Storia: ")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t
    }

    public static func mode(_ m: String) -> String {
        switch m.lowercased() { case "story": "Storia"; case "online": "Online"; case "both": "Storia e Online"; default: m.capitalized }
    }
    public static func edition(_ e: String) -> String {
        switch e.lowercased() { case "standard": "Standard"; case "special", "deluxe": "Speciale"; default: e.capitalized }
    }

    public static func protagonist(_ p: String?) -> String? {
        switch p?.lowercased() { case "jason": "Jason"; case "lucia": "Lucia"; case "both": "Entrambi"; case "either": "Uno dei due"; case nil: nil; case let o?: o.capitalized }
    }

    private static let zones = ["head": "Testa", "face": "Viso", "neck": "Collo", "torso": "Torso", "chest": "Petto", "back": "Schiena", "stomach": "Addome",
                                "right-arm": "Braccio destro", "left-arm": "Braccio sinistro", "right-leg": "Gamba destra", "left-leg": "Gamba sinistra",
                                "right-hand": "Mano destra", "left-hand": "Mano sinistra", "arms": "Braccia", "legs": "Gambe", "hands": "Mani"]
    public static func zone(_ z: String) -> String { zones[z] ?? z.replacingOccurrences(of: "-", with: " ").capitalized }

    private static let how = ["store": "In negozio", "wardrobe": "Nel guardaroba", "collectible": "Collezionabile", "mission": "Da missione",
                              "reward": "Ricompensa", "unlock": "Da sbloccare"]
    public static func howObtained(_ h: String) -> String { how[h] ?? h.capitalized }

    /// Glossario parola per parola per le etichette brevi dei siti (robbery chips, dettagli, esiti).
    private static let glossary: [(String, String)] = [
        ("Chapter", "Capitolo"), ("County", "Contea"), ("Large", "Grande"), ("Medium", "Medio"), ("Small", "Piccolo"),
        ("Vault", "Caveau"), ("Bank", "Banca"), ("Banks", "Banche"), ("Fence", "Ricettatore"), ("Fences", "Ricettatori"),
        ("Illegal operations", "Attività illegali"), ("Stick ups", "Rapine a mano armata"), ("Stick-ups", "Rapine a mano armata"),
        ("Safe codes", "Codici delle casseforti"), ("Random", "Casuale"), ("Downtown", "Centro"), ("unconfirmed", "non confermato"),
        ("Any chapter", "Qualsiasi capitolo"), ("any chapter", "qualsiasi capitolo"), ("Jewelry", "Gioielleria"), ("Pawn", "Pegni"),
        ("Gas station", "Distributore"), ("Convenience", "Minimarket"), ("Armored", "Blindato"), ("truck", "furgone")
    ]
    public static func phrase(_ s: String) -> String {
        var t = s
        for (a, b) in glossary { t = t.replacingOccurrences(of: a, with: b) }
        return t
    }

    /// "$8.6k to $11.3k" → "da $8,6k a $11,3k"
    public static func pay(_ s: String) -> String {
        var t = s
        if let r = t.range(of: " to ") { t = "da " + t[..<r.lowerBound] + " a " + t[r.upperBound...] }
        let comma = t.replacingOccurrences(of: #"(\d)\.(\d)"#, with: "$1,$2", options: .regularExpression)
        return comma.replacingOccurrences(of: "Varies", with: "Variabile").replacingOccurrences(of: "varies", with: "variabile")
    }
}
