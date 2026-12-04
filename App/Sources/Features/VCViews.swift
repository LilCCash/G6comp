import SwiftUI
import ViceCityKit

/// Etichetta italiana dello stato di un segreto (attributo `status` di vice-city.app).
func secretStatusLabel(_ status: String?) -> (text: String, color: Color)? {
    switch status {
    case "in-game": return ("Confermato nel gioco", VC.turquoise)
    case "rockstar": return ("Mostrato da Rockstar", VC.turquoise)
    case "trailer": return ("Visto nel trailer", VC.orange)
    case "community": return ("Scoperta della community", VC.orange)
    default: return nil
    }
}

private func subtitle(_ e: VCEntry) -> String {
    var parts: [String?] = [e.text("kind_label") ?? e.text("category") ?? e.text("kind"), e.text("character"), e.text("style"), e.text("store"), e.text("place")]
    if let lo = e.number("take_min"), let hi = e.number("take_max") { parts.append("$\(Int(lo).formatted())–$\(Int(hi).formatted())") }
    if let p = e.attributes["price"]?.object, let lo = p["min"]?.number, let hi = p["max"]?.number {
        parts.append(lo == hi ? "$\(Int(lo))" : "$\(Int(lo))–$\(Int(hi))")
    }
    parts.append(e.text("security").map { "sicurezza \($0)" })
    parts.append(secretStatusLabel(e.text("status"))?.text)
    return parts.compactMap { $0 }.joined(separator: " · ")
}

struct KeyPromptView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Serve la chiave vice-city.app", systemImage: "key")
        } description: {
            Text("Questi dati vengono da vice-city.app. Inserisci la tua chiave gratuita in Database › Fonti e aggiornamenti: l'app li scarica poco alla volta (5 richieste al giorno).")
        }
    }
}

struct VCListView: View {
    @Environment(AppStore.self) private var store
    let collection: ViceCityCollection
    var character: String?
    @State private var query = ""

    private var items: [VCEntry] {
        let all = store.entries(collection).filter { e in
            guard let c = character else { return true }
            let who = e.text("character")
            return who == nil || who?.localizedCaseInsensitiveContains(c) == true
        }
        let q = TextNormalizer.normalize(query)
        return q.isEmpty ? all : all.filter { TextNormalizer.normalize($0.name + " " + subtitle($0)).contains(q) }
    }

    var body: some View {
        List {
            if store.entries(collection).isEmpty {
                if store.hasViceCityKey {
                    let st = store.vcStates[collection]
                    ContentUnavailableView("Nessuna voce ancora", systemImage: "arrow.down.circle",
                                           description: Text(st?.complete == true ? "La fonte non ha voci per questa sezione." : "Scaricamento graduale in corso (quota giornaliera del piano gratuito). Riprova da Fonti e aggiornamenti."))
                } else { KeyPromptView() }
            }
            ForEach(items) { e in
                NavigationLink(value: Route.entry(collection: collection.rawValue, slug: e.slug)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.isSpoiler && !store.showSpoilers ? "Voce nascosta (spoiler)" : e.name)
                        let sub = subtitle(e)
                        if !sub.isEmpty { Text(sub).font(.caption).foregroundStyle(.secondary).lineLimit(2) }
                    }
                }
            }
            if let st = store.vcStates[collection], !st.complete, !st.entries.isEmpty {
                Text("Scaricate \(st.entries.count)\(st.total.map { " di \($0)" } ?? ""): le altre arrivano nei prossimi giorni.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .searchable(text: $query, prompt: "Filtra")
        .navigationTitle(character.map { "\(collection.title) · \($0)" } ?? collection.title)
        .vcScreen()
    }
}

struct VCEntryDetailView: View {
    @Environment(AppStore.self) private var store
    let entry: VCEntry
    let collection: ViceCityCollection

    private static let hidden: Set<String> = ["image", "image_credit", "gallery", "map_pin", "map_url", "position", "verification", "status", "see_also"]
    /// Valori sensibili (codici di casseforti e porte): coperti come gli spoiler.
    private static let sensitive: Set<String> = ["code", "safe_code"]

    private var rows: [(String, String)] {
        entry.attributes.keys.sorted().compactMap { k in
            guard !Self.hidden.contains(k), let v = entry.attributes[k]?.text() else { return nil }
            return (k.replacingOccurrences(of: "_", with: " ").capitalized, v)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SpoilerGate(isSpoiler: entry.isSpoiler) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let img = entry.text("image").flatMap(URL.init(string:)) {
                            CachedImage(urls: [img]).clipShape(RoundedRectangle(cornerRadius: 12))
                            Text("Immagine: \(entry.text("image_credit") ?? "vice-city.app")").font(.caption2).foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            if let s = secretStatusLabel(entry.text("status")) {
                                Text(s.text).font(.caption.weight(.bold)).padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(s.color.opacity(0.2), in: Capsule()).foregroundStyle(s.color)
                            }
                            if entry.verifiedInGame == true {
                                Label("Verificato nel gioco", systemImage: "checkmark.seal").font(.caption).foregroundStyle(VC.turquoise)
                            } else if let r = entry.reliability {
                                Text("Affidabilità: \(r)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        if let s = entry.summary { Text(s).font(.subheadline) }
                        ForEach(rows, id: \.0) { label, value in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(label.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                                if Self.sensitive.contains(label.lowercased().replacingOccurrences(of: " ", with: "_")) {
                                    SpoilerGate(isSpoiler: true) { Text(value).font(.body.monospaced()) }
                                } else {
                                    Text(value).font(.body)
                                }
                            }
                        }
                        if let gallery = entry.attributes["gallery"]?.array {
                            ForEach(Array(gallery.compactMap { $0.text() }.compactMap(URL.init(string:)).enumerated()), id: \.offset) { _, u in
                                CachedImage(urls: [u]).clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel()
                }

                if let pos = entry.position {
                    Button { store.showOnMap(focus: pos) } label: {
                        Label("Mostra sulla mappa", systemImage: "map").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).tint(VC.pink)
                }

                ProgressControls(key: "entry:\(collection.rawValue)/\(entry.slug)", doneLabel: collection == .secrets ? "Scoperto" : "Fatto")
                    .panel(glow: VC.turquoise)

                VStack(alignment: .leading, spacing: 4) {
                    SectionTitle("Fonti")
                    AttributionLink(provenance: entry.provenance)
                    ForEach(entry.sources ?? [], id: \.url) { s in
                        if let u = URL(string: s.url) { Link(s.site ?? s.url, destination: u).font(.footnote) }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(entry.name).navigationBarTitleDisplayMode(.inline)
        .vcScreen()
    }
}
