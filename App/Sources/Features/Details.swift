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
                                Text(value ?? "").font(.body)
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
    let weapon: Weapon
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: weapon.spoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let s = weapon.summary { Text(s).font(.subheadline) }
                        StatBar(label: "Danno", value: weapon.damage)
                        StatBar(label: "Precisione", value: weapon.accuracy)
                        StatBar(label: "Gittata", value: weapon.range)
                        detail("Classe", weapon.class); detail("Produttore", weapon.manufacturer)
                        detail("Ispirata a", weapon.realLife)
                        detail("Caricatore", weapon.clipSize.map(String.init))
                        detail("Cadenza", weapon.fireRate.map { String(format: "%g", $0) })
                        detail("Prezzo", weapon.price.map { "$\($0.formatted())" } ?? "N/D")
                        detail("Sblocco", weapon.unlock); detail("Accessori", weapon.attachments)
                    }
                    .panel()
                }
                ProgressControls(key: "weapon:\(weapon.id)", doneLabel: "Trovata", showOwned: true).panel(glow: VC.turquoise)
                AttributionLink(provenance: weapon.provenance)
            }
            .padding()
        }
        .navigationTitle(weapon.name).navigationBarTitleDisplayMode(.inline)
        .vcScreen()
    }

    @ViewBuilder private func detail(_ l: String, _ v: String?) -> some View {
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: vehicle.spoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let s = vehicle.summary { Text(s).font(.subheadline) }
                        StatBar(label: "Velocità", value: vehicle.speed)
                        StatBar(label: "Accelerazione", value: vehicle.acceleration)
                        StatBar(label: "Tenuta", value: vehicle.handling)
                        StatBar(label: "Fuoristrada", value: vehicle.offroad)
                        StatBar(label: "Robustezza", value: vehicle.strength)
                        Divider()
                        row("Marca", vehicle.manufacturer); row("Classe", vehicle.class); row("Tipo", vehicle.type)
                        row("Trazione", vehicle.drivetrain); row("Posti", vehicle.seats.map(String.init))
                        row("Vel. max", vehicle.topSpeedMph.map { "\($0) mph" })
                        row("Ispirata a", vehicle.realLife)
                        row("Edizione", vehicle.edition); row("Modalità", vehicle.mode)
                        row("Prezzo", vehicle.price.map { "$\($0.formatted())" } ?? "N/D (non indicato dalla fonte)")
                    }
                    .panel()
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle("Dove trovarla")
                    Button { store.showOnMap(categories: ["mod-shops"]) } label: {
                        Label("Officine di personalizzazione sulla mappa", systemImage: "wrench.and.screwdriver")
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

                VStack(alignment: .leading, spacing: 6) {
                    SectionTitle("Personalizzazioni")
                    Text("Nessuna fonte verificata offre un catalogo di modifiche per singolo veicolo (cerchi, paraurti, spoiler, prezzi). Per non mostrare dati inventati la sezione resta vuota; vedi DATA_SOURCES.md per le fonti da integrare.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.anthracite)

                ProgressControls(key: "vehicle:\(vehicle.id)", doneLabel: "Trovato", showOwned: true).panel(glow: VC.turquoise)
                AttributionLink(provenance: vehicle.provenance)
            }
            .padding()
        }
        .navigationTitle(vehicle.name).navigationBarTitleDisplayMode(.inline)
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

    /// Le note di casseforti ed easter egg possono contenere codici o soluzioni: coperte per default.
    private var noteIsSpoiler: Bool { ["safes", "easter-eggs", "illegal-operations", "criminal-compounds"].contains(place.categorySlug) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(place.categoryName).font(.caption.weight(.bold)).foregroundStyle(VC.color(forGroup: place.group))
                    if let a = place.area { Label(a, systemImage: "mappin") .font(.subheadline) }
                    Text("Coordinate di gioco: x \(Int(place.coordinate.x)) m, y \(Int(place.coordinate.y)) m")
                        .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
                    if let note = place.note {
                        SpoilerGate(isSpoiler: noteIsSpoiler) { Text(note).font(.footnote) }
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
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name)
                        Text([p.categoryName, p.area].compactMap { $0 }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary)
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
