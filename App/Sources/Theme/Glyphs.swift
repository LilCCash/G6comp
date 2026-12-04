import SwiftUI
import ViceCityKit
#if canImport(Translation)
import Translation
#endif

/// Simboli SF per categoria della mappa: ogni puntino mostra di cosa si tratta.
enum MapGlyph {
    static let bySlug: [String: String] = [
        "casual-street": "tshirt.fill", "sportswear": "figure.run", "formal": "figure.stand", "souvenir-swimwear": "beach.umbrella.fill",
        "thrift": "hanger", "footwear": "shoeprints.fill",
        "meteorites": "sparkle", "cocaine-flamingos": "bird.fill", "scoop-containers": "shippingbox.fill", "doubloons": "dollarsign.circle.fill",
        "ahol-street-art": "paintpalette.fill", "murals": "photo.artframe", "underwater": "water.waves", "waink-scans": "qrcode.viewfinder",
        "reading": "book.fill", "style-magazines": "magazine.fill", "tattoo-magazines": "book.closed.fill", "luxury-watches": "applewatch",
        "book-swaps": "books.vertical.fill", "playlists": "music.note.list", "kenton-treasures": "shippingbox", "meditations": "leaf.fill",
        "stunt-jumps": "arrow.up.right", "under-the-bridge": "road.lanes", "knife-flights": "airplane.departure", "base-jumps": "arrow.down.to.line",
        "drone-races": "airplane.circle.fill", "races": "flag.checkered", "race-challenges": "stopwatch.fill",
        "random-events": "questionmark.circle.fill", "basketball": "basketball.fill", "pool": "circle.grid.3x3.fill", "arcade": "gamecontroller.fill",
        "fishing": "fish.fill", "shooting-ranges": "target", "gyms": "dumbbell.fill", "golf": "figure.golf", "mini-golf": "flag.fill",
        "easter-eggs": "sparkles", "car-meets": "car.2.fill",
        "safes": "lock.fill", "towable-atms": "box.truck.fill", "banks": "building.columns.fill", "jewelry-stores": "diamond.fill",
        "payday-loans": "percent", "illegal-operations": "exclamationmark.triangle.fill", "criminal-compounds": "house.and.flag.fill",
        "contacts": "person.crop.circle.fill", "pawn-shops": "bag.fill",
        "bars-clubs": "wineglass.fill", "cafes": "cup.and.saucer.fill", "fast-food": "fork.knife", "street-food": "takeoutbag.and.cup.and.straw.fill",
        "convenience-stores": "cart.fill", "liquor-stores": "waterbottle.fill", "electronics": "desktopcomputer", "gun-stores": "scope",
        "barbers": "scissors", "tattoos": "pencil.tip", "atms": "banknote.fill",
        "gas-stations": "fuelpump.fill", "ev-chargers": "bolt.car.fill", "mod-shops": "wrench.and.screwdriver.fill", "pay-n-spray": "paintbrush.fill",
        "car-washes": "drop.fill", "garages": "car.fill", "standout-vehicles": "star.fill", "contact-cars": "car.side.fill",
        "train-stations": "tram.fill", "ferry-terminals": "ferry.fill", "bus-stops": "bus.fill",
        "landmark-real": "building.2.fill", "landmark-named": "building.fill", "airports": "airplane", "marinas": "sailboat.fill",
        "public-services": "cross.case.fill", "safehouses": "house.fill", "sights": "binoculars.fill", "landmark-unnamed": "square.fill",
        "gtatown-safe-codes": "lock.fill", "gtatown-robberies": "banknote.fill"
    ]
    static let byGroup: [String: String] = [
        "Clothing and shoe stores": "tshirt.fill", "Collectibles": "sparkle", "Collectible cards": "rectangle.portrait.on.rectangle.portrait.fill",
        "Stunts and races": "flag.checkered", "Activities": "gamecontroller.fill", "Crime": "lock.fill", "Food and drink": "fork.knife",
        "Shops and services": "bag.fill", "Cars and travel": "car.fill", "Landmarks": "building.2.fill"
    ]
    static func symbol(slug: String, group: String = "") -> String {
        if let s = bySlug[slug] { return s }
        if slug.hasPrefix("cards-") { return "rectangle.portrait.on.rectangle.portrait.fill" }
        return byGroup[group] ?? "mappin"
    }
}

extension AppStore {
    /// Categorie raggruppate (incluse quelle aggiunte da altre fonti), nomi già in italiano.
    var categoryGroups: [(group: String, cats: [MapCategory])] {
        var byGroup: [String: [MapCategory]] = [:]
        var known = Set<String>()
        for c in categories { byGroup[c.group, default: []].append(c); known.insert(c.slug) }
        var extra: [String: MapCategory] = [:]
        for p in places where !known.contains(p.categorySlug) {
            let e = extra[p.categorySlug]
            extra[p.categorySlug] = MapCategory(slug: p.categorySlug, name: IT.category(slug: p.categorySlug, fallback: p.categoryName),
                                                group: p.group, count: (e?.count ?? 0) + 1, sourceID: p.provenance.first?.sourceID ?? "")
        }
        for c in extra.values { byGroup[c.group, default: []].append(c) }
        let order = ["Crime", "Collectibles", "Collectible cards", "Stunts and races", "Activities", "Cars and travel", "Shops and services",
                     "Clothing and shoe stores", "Food and drink", "Landmarks"]
        return byGroup.keys.sorted { (order.firstIndex(of: $0) ?? 99, $0) < (order.firstIndex(of: $1) ?? 99, $1) }
            .map { g in (group: g, cats: byGroup[g]!.sorted { $0.name < $1.name }) }
    }
}

/// Testo lungo con pulsante "Traduci": usa la traduzione di sistema (iOS 17.4+), senza servizi esterni.
struct TranslatableText: View {
    let text: String
    var font: Font = .footnote
    @State private var show = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).font(font).foregroundStyle(.secondary)
            if #available(iOS 17.4, *), looksEnglish {
                Button { show = true } label: { Label("Traduci in italiano", systemImage: "character.bubble").font(.caption2) }
                    .buttonStyle(.plain).foregroundStyle(VC.turquoise)
                    .translationPresentation(isPresented: $show, text: text)
            }
        }
    }

    private var looksEnglish: Bool {
        let t = " " + text.lowercased() + " "
        return [" the ", " and ", " you ", " to ", " with ", " for ", " is "].contains { t.contains($0) }
    }
}

/// Miniatura quadrata: foto se c'è, altrimenti un riquadro con il simbolo (e il colore del capo).
struct Thumb: View {
    let urls: [URL]
    var symbol = "photo"
    var tint: Color = VC.purple
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(LinearGradient(colors: [tint.opacity(0.55), tint.opacity(0.18)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: symbol).font(.system(size: size * 0.38, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
            if !urls.isEmpty { ThumbImage(urls: urls) }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white.opacity(0.15), lineWidth: 1))
    }
}

/// Carica l'immagine solo quando compare e non mostra segnaposto se manca (resta il riquadro sotto).
struct ThumbImage: View {
    @Environment(AppStore.self) private var store
    let urls: [URL]
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: .fill) } else { Color.clear }
        }
        .task(id: urls) {
            image = nil
            if let r = await store.images.firstAvailable(urls) { image = UIImage(data: r.data) }
        }
    }
}

extension Color {
    /// Primo colore valido di un elenco di esadecimali.
    static func firstHex(_ hexes: [String], fallback: Color = VC.purple) -> Color {
        hexes.first.map { Color(hex: $0) } ?? fallback
    }
}

enum ClothingGlyph {
    static func symbol(_ type: String) -> String {
        switch type {
        case "tops": "tshirt.fill"; case "jackets": "hanger"; case "bottoms", "shorts": "figure.stand"; case "one-pieces", "sets": "figure.stand.dress"
        case "swimwear": "beach.umbrella.fill"; case "shoes": "shoeprints.fill"; case "headwear": "crown.fill"; case "eyewear": "eyeglasses"
        case "masks": "theatermasks.fill"; case "jewelry": "diamond.fill"; case "watches": "applewatch"; default: "bag.fill"
        }
    }
}
