import SwiftUI
import ViceCityKit

private func moneyRange(_ lo: Int?, _ hi: Int?) -> String? {
    switch (lo, hi) {
    case let (l?, h?) where l != h: "$\(l.formatted()) – $\(h.formatted())"
    case let (l?, _): "$\(l.formatted())"
    default: nil
    }
}

// MARK: Abbigliamento

struct ClothingListView: View {
    @Environment(AppStore.self) private var store
    let who: Protagonist
    @State private var query = ""
    @State private var type: String?

    private var items: [ClothingItem] {
        let q = TextNormalizer.normalize(query)
        return store.clothing.filter { c in
            c.fits(who) && (type == nil || c.type == type)
                && (q.isEmpty || TextNormalizer.normalize(c.name + " " + (c.brand ?? "")).contains(q))
        }
    }

    var body: some View {
        let list = items
        List {
            Section {
                Picker("Tipo", selection: $type) {
                    Text("Tutti").tag(String?.none)
                    ForEach(ClothingItem.typeTitles.sorted { $0.value < $1.value }, id: \.key) { Text($0.value).tag(String?.some($0.key)) }
                }
            } footer: { Text("\(list.count) capi · foto dei giocatori dove disponibili (circa un capo su quattro), altrimenti anteprima con i colori · \(StyleCredits.clothing)") }
            ForEach(list) { c in
                NavigationLink(value: Route.clothing(c.id)) {
                    HStack(spacing: 12) {
                        Thumb(urls: c.photoURL.map { [$0] } ?? [], symbol: ClothingGlyph.symbol(c.type), tint: Color.firstHex(c.hexes), size: 60)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(c.name)
                            Text([c.typeTitle, c.brand, moneyRange(c.minPrice, c.maxPrice)].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            Swatches(hexes: c.hexes, limit: 6)
                        }
                    }
                }
            }
        }
        .searchable(text: $query, prompt: "Cerca capo o marca")
        .overlay { if store.clothing.isEmpty { MissingData("Il catalogo si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle("Abbigliamento · \(who.title)").navigationBarTitleDisplayMode(.inline)
        .vcScreen()
    }
}

struct ClothingDetailView: View {
    @Environment(AppStore.self) private var store
    let slug: String

    private static let howTitles = ["store": "In vendita nei negozi", "wardrobe": "Guardaroba (già tuo o ricompensa)", "collectible": "Collezionabile"]

    var body: some View {
        if let c = store.clothing.first(where: { $0.id == slug }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let u = c.photoURL {
                        VStack(alignment: .leading, spacing: 4) {
                            CachedImage(urls: [u]).frame(maxHeight: 320).clipShape(RoundedRectangle(cornerRadius: 12))
                            Text("Foto\(c.photoColor.map { " (\($0))" } ?? "")\(c.photoBy.map { " di \($0)" } ?? "") · gta6help.com · © Rockstar Games").font(.caption2).foregroundStyle(.secondary)
                        }
                    } else {
                        Thumb(urls: [], symbol: ClothingGlyph.symbol(c.type), tint: Color.firstHex(c.hexes), size: 120).frame(maxWidth: .infinity)
                        Text("Nessuna foto disponibile per questo capo nelle fonti pubbliche.").font(.caption2).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(c.typeTitle).font(.caption).foregroundStyle(.secondary)
                        if let b = c.brand { row("Marca", b) }
                        row("Per", c.who.map { $0.capitalized }.joined(separator: " e "))
                        row("Prezzo", moneyRange(c.minPrice, c.maxPrice) ?? "Non in vendita")
                        row("Come si ottiene", Self.howTitles[c.how] ?? c.howTitle)
                        if !c.hexes.isEmpty { HStack { Text("Colori").font(.caption).foregroundStyle(.secondary).frame(width: 96, alignment: .leading); Swatches(hexes: c.hexes, limit: 14) } }
                        if c.prices.count > 1 { row("Colorazioni", "\(c.prices.count)") }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel()

                    if !c.stores.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle("Dove si compra (\(c.stores.count))")
                            ForEach(c.stores, id: \.self) { name in storeRow(name) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.pink)
                    }
                    ProgressControls(key: "clothing:\(c.id)", doneLabel: "Posseduto", showOwned: true).panel(glow: VC.turquoise)
                    if let u = c.url { Link(destination: u) { Label("Data: gta6help.com", systemImage: "link").font(.footnote) } }
                }
                .padding()
            }
            .navigationTitle(c.name).navigationBarTitleDisplayMode(.inline).vcScreen()
        } else { MissingView() }
    }

    @ViewBuilder private func storeRow(_ name: String) -> some View {
        let key = TextNormalizer.key(name)
        let matches = store.places.filter { TextNormalizer.key($0.name) == key }
        HStack {
            Text(name).font(.footnote)
            Spacer()
            if let first = matches.first {
                Button { store.showOnMap(placeID: first.id) } label: {
                    Label(matches.count > 1 ? "\(matches.count) sedi" : "Mappa", systemImage: "mappin.and.ellipse").font(.caption)
                }
                .buttonStyle(.bordered).tint(VC.pink)
            } else {
                Text("posizione N/D").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private func row(_ l: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(l).font(.caption).foregroundStyle(.secondary).frame(width: 96, alignment: .leading)
            Text(v).font(.footnote)
        }
    }
}

// MARK: Capelli, barba, tatuaggi

struct BeautyListView: View {
    @Environment(AppStore.self) private var store
    let who: Protagonist
    let kinds: [BeautyKind]
    let title: String
    @State private var query = ""

    private var items: [BeautyItem] {
        let q = TextNormalizer.normalize(query)
        return store.beauty.filter { b in
            kinds.contains(b.kind) && b.fits(who) && (q.isEmpty || TextNormalizer.normalize(b.name + " " + (b.zone ?? "") + " " + b.places.joined(separator: " ")).contains(q))
        }
        .sorted { ($0.zone ?? "", $0.name) < ($1.zone ?? "", $1.name) }
    }

    var body: some View {
        let list = items
        let zones = Array(Set(list.compactMap(\.zone))).sorted()
        List {
            if zones.isEmpty {
                Section { rows(list) } footer: { Text("\(list.count) voci · le fonti pubbliche non hanno foto di acconciature e tatuaggi: anteprima con simbolo e colori · \(StyleCredits.beauty)") }
            } else {
                ForEach(zones, id: \.self) { z in
                    let inZone = list.filter { $0.zone == z }
                    Section(IT.zone(z) + " (\(inZone.count))") { rows(inZone) }
                }
                Section { EmptyView() } footer: { Text(StyleCredits.beauty) }
            }
        }
        .searchable(text: $query, prompt: "Cerca")
        .overlay { if store.beauty.isEmpty { MissingData("Il catalogo si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle("\(title) · \(who.title)").navigationBarTitleDisplayMode(.inline)
        .vcScreen()
    }

    @ViewBuilder private func rows(_ items: [BeautyItem]) -> some View {
        ForEach(items) { b in
            NavigationLink(value: Route.beauty(b.id)) {
                HStack(spacing: 12) {
                    Thumb(urls: [], symbol: BeautyGlyph.symbol(b.kind), tint: Color.firstHex(b.hexes, fallback: VC.pink), size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.name)
                        Text(b.places.prefix(2).joined(separator: ", ") + (b.places.count > 2 ? " +\(b.places.count - 2)" : ""))
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    if !b.hexes.isEmpty { Swatches(hexes: b.hexes, limit: 4) }
                    if let p = b.price { Text("$\(p.formatted())").font(.footnote.monospacedDigit()).foregroundStyle(.secondary) }
                }
            }
        }
    }
}

struct BeautyDetailView: View {
    @Environment(AppStore.self) private var store
    let id: String
    var body: some View {
        if let b = store.beauty.first(where: { $0.id == id }) {
            InfoDetailView(
                key: "beauty:\(b.id)", title: b.name, spoiler: false,
                provenance: Provenance(sourceID: GTATown.sourceID, url: b.kind == .tattoo ? GTATownBeauty.tattooURL.absoluteString : GTATownBeauty.hairURL.absoluteString, attribution: StyleCredits.beauty),
                doneLabel: "Fatto", rows: [
                    ("Tipo", b.kind.title), ("Zona del corpo", b.zoneTitle), ("Per", b.who.map { $0.capitalized }.joined(separator: " e ")),
                    ("Prezzo", b.price.map { "$\($0.formatted())" }),
                    ("Colori disponibili", b.colourCount.map { "\($0)" }),
                    ("Dove", b.places.joined(separator: ", "))])
        } else { MissingView() }
    }
}

// MARK: Personalizzazione veicolo

struct VehicleCustomizationSection: View {
    @Environment(AppStore.self) private var store
    let vehicle: Vehicle
    @State private var catalog: VehicleCatalog?
    @State private var loaded = false

    private var builds: [BuildSummary] { store.builds.filter { $0.vehicleSlug == vehicle.slug } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle("Parti e prezzi")
                if let c = catalog {
                    if let s = c.summary { Text(s).font(.footnote.weight(.semibold)) }
                    if let n = c.note { Text(n).font(.caption).foregroundStyle(.secondary) }
                    ForEach(c.shops, id: \.name) { shop in
                        let found = WorkshopLinker.workshops(named: shop.name, in: store.places)
                        if let first = found.first {
                            Button { store.showOnMap(placeID: first.id) } label: {
                                Label(shop.name + (shop.area.map { " · \($0)" } ?? ""), systemImage: "wrench.and.screwdriver")
                            }.buttonStyle(.bordered).tint(VC.pink)
                        } else {
                            Label(shop.name + (shop.area.map { " · \($0)" } ?? ""), systemImage: "wrench.and.screwdriver").font(.footnote)
                        }
                    }
                    ForEach(c.groups) { g in
                        DisclosureGroup("\(g.title) (\(g.parts.count))") {
                            ForEach(g.parts, id: \.name) { p in
                                HStack { Text(p.name).font(.footnote); Spacer(); Text("$\(p.price.formatted())").font(.footnote.monospacedDigit()).foregroundStyle(.secondary) }
                            }
                        }
                        .font(.subheadline)
                    }
                    Text("Source: gtatown.com").font(.caption2).foregroundStyle(.secondary)
                } else if !loaded {
                    ProgressView()
                } else {
                    Text(store.enabledSources.contains("gtatown-style")
                         ? "Parti non disponibili (rete assente e nessuna copia in cache, oppure la scheda non le elenca)."
                         : "Fonte GTA Town (parti e build) spenta: attivala in Database › Fonti.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.anthracite)

            if !builds.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle("Build dei giocatori (\(builds.count))")
                    ForEach(builds) { b in
                        NavigationLink(value: Route.build(b.id)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(b.title).font(.footnote)
                                    Text([b.builder.map { "di \($0)" }, b.partsLabel, b.cost].compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                                Spacer(); Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.orange)
            }
        }
        .task(id: vehicle.slug) { catalog = await store.vehicleCatalog(slug: vehicle.slug); loaded = true }
    }
}

struct BuildDetailView: View {
    @Environment(AppStore.self) private var store
    let id: String
    @State private var detail: BuildDetail?
    @State private var loaded = false

    var body: some View {
        let summary = store.builds.first { $0.id == id }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    if let d = detail {
                        if !d.paint.isEmpty { row("Vernice", d.paint.joined(separator: ", ")) }
                        if let w = d.wheels { row("Cerchi", w) }
                        if !d.parts.isEmpty {
                            SectionTitle("Parti")
                            ForEach(d.parts, id: \.name) { p in
                                HStack { Text(p.name).font(.footnote); Spacer(); if let l = p.priceLabel { Text(l).font(.caption).foregroundStyle(.secondary) } }
                            }
                        } else { Text("Build senza parti elencate (stock).").font(.footnote).foregroundStyle(.secondary) }
                        if let c = d.credit { Text(c).font(.caption).foregroundStyle(.secondary) }
                    } else if !loaded { ProgressView() }
                    else { Text("Dettagli non disponibili offline.").font(.footnote).foregroundStyle(.secondary) }
                    if let s = summary, let cost = s.cost { row("Costo parti note", cost) }
                    if let shop = summary?.shopSlug { row("Officina", HTMLTitle.fromSlug(shop)) }
                }
                .frame(maxWidth: .infinity, alignment: .leading).panel()
                ProgressControls(key: "build:\(id)", doneLabel: "Realizzata").panel(glow: VC.turquoise)
                if let u = summary?.url { Link(destination: u) { Label("Source: gtatown.com", systemImage: "link").font(.footnote) } }
                Text("Build pubblicata da un giocatore: non è un dato verificato da GTA Town.").font(.caption2).foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle(detail?.title ?? summary?.title ?? "Build").navigationBarTitleDisplayMode(.inline)
        .task { detail = await store.buildDetail(id: id); loaded = true }
        .vcScreen()
    }

    @ViewBuilder private func row(_ l: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(l).font(.caption).foregroundStyle(.secondary).frame(width: 110, alignment: .leading)
            Text(v).font(.footnote)
        }
    }
}

private enum HTMLTitle {
    static func fromSlug(_ s: String) -> String { s.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ") }
}

struct MissingData: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding()
    }
}


enum BeautyGlyph {
    static func symbol(_ k: BeautyKind) -> String {
        switch k {
        case .hairstyle: "scissors"; case .creative: "sparkles"; case .hairColour, .facialColour: "paintpalette.fill"
        case .facialHair: "face.smiling"; case .tattoo: "pencil.tip"
        }
    }
}
