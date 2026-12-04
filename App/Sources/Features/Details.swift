import SwiftUI
import ViceCityKit

/// Testo coperto finché l'utente non sceglie di mostrarlo (spoiler).
struct SpoilerGate<Content: View>: View {
    @Environment(AppStore.self) private var store
    let isSpoiler: Bool
    @ViewBuilder var content: () -> Content
    @State private var revealed = false

    var body: some View {
        if isSpoiler && !store.showSpoilers && !revealed {
            Button { revealed = true } label: {
                Label("Spoiler: tocca per mostrare", systemImage: "eye.slash")
                    .frame(maxWidth: .infinity).padding(12)
                    .background(VC.anthracite, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        } else {
            content()
        }
    }
}

/// Scheda generica etichetta/valore per armi, missioni, trucchi, trofei, sfide.
struct InfoDetailView: View {
    let key: String
    let title: String
    let spoiler: Bool
    let provenance: Provenance
    var doneLabel = "Completato"
    let rows: [(String, String?)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: spoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(rows.filter { $0.1 != nil }, id: \.0) { label, value in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(label.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                                if (value ?? "").count > 60 { TranslatableText(text: value ?? "", font: .body) } else { Text(value ?? "").font(.body) }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .panel()
                }
                ProgressControls(key: key, doneLabel: doneLabel).panel(glow: VC.turquoise)
                AttributionLink(provenance: provenance)
            }
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .vcScreen()
    }
}

struct WeaponDetailView: View {
    @Environment(AppStore.self) private var store
    let weapon: Weapon
    @State private var detail: WeaponDetail?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: weapon.spoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        CachedImage(urls: GTATownDetails.weaponImageCandidates(slug: weapon.slug, shareCard: detail?.shareCard))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        if let s = weapon.summary { TranslatableText(text: s, font: .subheadline) }
                        StatBar(label: "Danno", value: weapon.damage)
                        StatBar(label: "Precisione", value: weapon.accuracy)
                        StatBar(label: "Gittata", value: weapon.range)
                        row("Classe", weapon.class.map(IT.weaponClass)); row("Produttore", weapon.manufacturer)
                        row("Ispirata a", weapon.realLife)
                        row("Caricatore", weapon.clipSize.map(String.init))
                        row("Cadenza", weapon.fireRate.map { String(format: "%g", $0) })
                        row("Prezzo", weapon.price.map { "$\($0.formatted())" } ?? "N/D")
                        row("Sblocco", weapon.unlock); row("Accessori", weapon.attachments)
                    }
                    .panel()
                    if let w = self.detail?.where, !w.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle("Dove trovarla")
                            ForEach(Array(w.enumerated()), id: \.offset) { _, item in
                                Text([item.area, item.text].compactMap { $0 }.joined(separator: ": ")).font(.footnote)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.turquoise)
                    }
                }
                ProgressControls(key: "weapon:\(weapon.id)", doneLabel: "Trovata", showOwned: true).panel(glow: VC.turquoise)
                AttributionLink(provenance: weapon.provenance)
            }
            .padding()
        }
        .navigationTitle(weapon.name).navigationBarTitleDisplayMode(.inline)
        .task { self.detail = await store.weaponDetail(slug: weapon.slug) }
        .vcScreen()
    }

    @ViewBuilder private func row(_ l: String, _ v: String?) -> some View {
        if let v {
            HStack(alignment: .top) {
                Text(l).font(.caption).foregroundStyle(.secondary).frame(width: 96, alignment: .leading)
                Text(v).font(.footnote)
            }
        }
    }
}

struct VehicleDetailView: View {
    @Environment(AppStore.self) private var store
    let vehicle: Vehicle
    @State private var detail: VehicleDetail?

    private var workshopNames: [String] { WorkshopLinker.workshopNames(fromSummary: vehicle.summary) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: vehicle.spoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        VehicleThumb(vehicle: vehicle, aspect: 1.6, large: true)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        Text("Foto: gtatown.com · © Rockstar Games (non esiste per tutti i veicoli)").font(.caption2).foregroundStyle(.secondary)
                        if let s = vehicle.summary { TranslatableText(text: s, font: .subheadline) }
                        StatBar(label: "Velocità", value: vehicle.speed)
                        StatBar(label: "Accelerazione", value: vehicle.acceleration)
                        StatBar(label: "Tenuta", value: vehicle.handling)
                        StatBar(label: "Fuoristrada", value: vehicle.offroad)
                        StatBar(label: "Robustezza", value: vehicle.strength)
                        Divider()
                        row("Marca", vehicle.manufacturer); row("Classe", vehicle.class.map(IT.vehicleClass)); row("Tipo", IT.vehicleType(vehicle.type))
                        row("Trazione", vehicle.drivetrain.map(IT.drivetrain)); row("Posti", vehicle.seats.map(String.init))
                        row("Vel. max", vehicle.topSpeedMph.map { "\($0) mph" })
                        row("Ispirata a", (detail?.basedOn?.joined(separator: ", ")) ?? vehicle.realLife)
                        row("Edizione", vehicle.edition.map(IT.edition)); row("Modalità", vehicle.mode.map(IT.mode))
                        row("Prezzo", vehicle.price.map { "$\($0.formatted())" } ?? "N/D (non indicato dalla fonte)")
                    }
                    .panel()
                }

                if let how = detail?.howToGet, !how.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle("Come ottenerla")
                        ForEach(Array(how.enumerated()), id: \.offset) { _, h in
                            VStack(alignment: .leading, spacing: 2) {
                                if let t = h.text { Text(t).font(.footnote) }
                                let extra = [h.vendor, h.price.map { "$\($0.formatted())" }].compactMap { $0 }.joined(separator: " · ")
                                if !extra.isEmpty { Text(extra).font(.caption).foregroundStyle(.secondary) }
                            }
                        }
                        if let n = detail?.note { Text(n).font(.caption).foregroundStyle(.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.orange)
                }

                if !workshopNames.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle("Officina di personalizzazione")
                        ForEach(workshopNames, id: \.self) { name in
                            let shops = WorkshopLinker.workshops(named: name, in: store.places)
                            if shops.isEmpty {
                                Text("\(name) (posizione non disponibile)").font(.footnote).foregroundStyle(.secondary)
                            } else {
                                ForEach(shops) { shop in
                                    Button { store.showOnMap(placeID: shop.id) } label: {
                                        Label("\(shop.name)" + (shop.area.map { " · \($0)" } ?? ""), systemImage: "wrench.and.screwdriver")
                                    }
                                    .buttonStyle(.bordered).tint(VC.pink)
                                }
                            }
                        }
                        Text("Fonte: descrizione GTA Town del veicolo (\"modded at …\").").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.pink)
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle("Sulla mappa")
                    Button { store.showOnMap(categories: ["mod-shops"]) } label: {
                        Label("Tutte le officine di personalizzazione", systemImage: "wrench.and.screwdriver")
                    }
                    Button { store.showOnMap(categories: ["pay-n-spray", "garages"]) } label: {
                        Label("Garage e Pay'n'Spray sulla mappa", systemImage: "car.garage")
                    }
                    Button { store.showOnMap(categories: ["standout-vehicles", "contact-cars"]) } label: {
                        Label("Veicoli speciali sulla mappa", systemImage: "mappin.and.ellipse")
                    }
                }
                .buttonStyle(.bordered).tint(VC.turquoise)
                .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.turquoise)

                VehicleCustomizationSection(vehicle: vehicle)

                ProgressControls(key: "vehicle:\(vehicle.id)", doneLabel: "Trovato", showOwned: true).panel(glow: VC.turquoise)
                AttributionLink(provenance: vehicle.provenance)
            }
            .padding()
        }
        .navigationTitle(vehicle.name).navigationBarTitleDisplayMode(.inline)
        .task { detail = await store.vehicleDetail(slug: vehicle.slug) }
        .vcScreen()
    }

    @ViewBuilder private func row(_ l: String, _ v: String?) -> some View {
        if let v {
            HStack(alignment: .top) {
                Text(l).font(.caption).foregroundStyle(.secondary).frame(width: 96, alignment: .leading)
                Text(v).font(.footnote)
            }
        }
    }
}

struct PlaceDetailView: View {
    @Environment(AppStore.self) private var store
    let place: MapPlace
    @State private var landmark: LandmarkDetail?

    /// Le note di casseforti ed easter egg possono contenere codici o soluzioni: coperte per default.
    private var noteIsSpoiler: Bool { ["safes", "easter-eggs", "illegal-operations", "criminal-compounds", "gtatown-safe-codes"].contains(place.categorySlug) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let lm = landmark {
                    VStack(alignment: .leading, spacing: 8) {
                        if let p = lm.igPhoto.flatMap(URL.init(string:)) {
                            CachedImage(urls: [p]).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        if let a = lm.igAddress { Text(a).font(.footnote) }
                        if let rl = lm.rlAddress {
                            SectionTitle("Controparte reale")
                            if let p = lm.rlPhoto.flatMap(URL.init(string:)) {
                                CachedImage(urls: [p]).clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            Text(rl).font(.footnote)
                        }
                        Text(GTADB.attribution).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.turquoise)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) { Image(systemName: MapGlyph.symbol(slug: place.categorySlug, group: place.group)); Text(place.categoryName) }.font(.caption.weight(.bold)).foregroundStyle(VC.color(forGroup: place.group))
                    if let a = place.area { Label(a, systemImage: "mappin") .font(.subheadline) }
                    Text("Coordinate di gioco: x \(Int(place.coordinate.x)) m, y \(Int(place.coordinate.y)) m")
                        .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
                    if let note = place.note {
                        SpoilerGate(isSpoiler: noteIsSpoiler) { TranslatableText(text: note, font: .footnote) }
                    }
                    switch place.trust {
                    case .unverified: Label("Posizione approssimativa", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(VC.orange)
                    case .community: Label("Dato della community", systemImage: "person.2").font(.caption).foregroundStyle(.secondary)
                    case .verified: Label("Verificato", systemImage: "checkmark.seal").font(.caption).foregroundStyle(VC.turquoise)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).panel()

                Button { store.showOnMap(placeID: place.id) } label: {
                    Label("Mostra sulla mappa", systemImage: "map").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).tint(VC.pink)

                ProgressControls(key: "place:\(place.id)", doneLabel: "Visitato").panel(glow: VC.turquoise)

                VStack(alignment: .leading, spacing: 4) {
                    SectionTitle("Fonti")
                    ForEach(place.provenance, id: \.self) { AttributionLink(provenance: $0) }
                }
            }
            .padding()
        }
        .navigationTitle(place.name).navigationBarTitleDisplayMode(.inline)
        .task { landmark = await store.landmark(forPlaceID: place.id) }
        .vcScreen()
    }
}

struct PlaceListView: View {
    @Environment(AppStore.self) private var store
    let title: String
    let categories: Set<String>
    @State private var query = ""

    private var items: [MapPlace] {
        let all = store.places(inCategories: categories)
        let q = TextNormalizer.normalize(query)
        let filtered = q.isEmpty ? all : all.filter { TextNormalizer.normalize($0.name + " " + ($0.area ?? "")).contains(q) }
        return Array(filtered.sorted { $0.name < $1.name }.prefix(500))
    }

    var body: some View {
        List {
            ForEach(items) { p in
                NavigationLink(value: Route.place(p.id)) {
                    HStack(spacing: 10) {
                        Image(systemName: MapGlyph.symbol(slug: p.categorySlug, group: p.group)).font(.footnote).foregroundStyle(.white)
                            .frame(width: 28, height: 28).background(VC.color(forGroup: p.group), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(p.name)
                            Text([p.categoryName, p.area].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if items.isEmpty {
                ContentUnavailableView("Nessun luogo", systemImage: "mappin.slash",
                                       description: Text("Dati non ancora scaricati o nessuna corrispondenza."))
            }
        }
        .searchable(text: $query, prompt: "Filtra")
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { store.showOnMap(categories: Array(categories)) } label: { Image(systemName: "map") }
                    .accessibilityLabel("Mostra sulla mappa")
            }
        }
        .vcScreen()
    }
}
