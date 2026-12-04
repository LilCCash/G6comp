import SwiftUI
import ViceCityKit

struct GlobalSearchView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var path: [Route] = []

    private static let titles: [SearchKind: String] = [
        .vehicle: "Veicoli", .weapon: "Armi", .mission: "Missioni", .cheat: "Trucchi",
        .trophy: "Trofei", .challenge: "Sfide", .place: "Luoghi", .entry: "Segreti, outfit, rapine, codici", .clothing: "Abbigliamento", .beauty: "Capelli e tatuaggi", .article: "Segreti, soldi, proprietà", .money: "Come fare soldi", .safe: "Casseforti"
    ]

    private let suggestions = ["Growler", "Cerchi", "Parrucchiere", "Blimp", "Cassa forte", "UFO", "Tatuaggi", "Officina"]

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    if !store.recentSearches.isEmpty {
                        Section("Recenti") {
                            ForEach(store.recentSearches, id: \.self) { r in Button(r) { query = r } }
                        }
                    }
                    Section("Suggerimenti") {
                        ForEach(suggestions, id: \.self) { s in Button(s) { query = s } }
                    }
                } else {
                    let groups = store.searchIndex.grouped(query)
                    if groups.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                    ForEach(groups, id: \.kind) { group in
                        Section(Self.titles[group.kind] ?? group.kind.rawValue) {
                            ForEach(group.hits, id: \.document.id) { hit in
                                Button { open(hit.document) } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(hit.document.title).foregroundStyle(.primary)
                                        if let s = hit.document.subtitle, !s.isEmpty { Text(s).font(.caption).foregroundStyle(.secondary) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Cerca in tutto")
            .navigationTitle("Cerca")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Chiudi") { dismiss() } } }
            .routeDestinations()
            .vcScreen()
        }
    }

    private func open(_ doc: SearchDocument) {
        store.rememberSearch(query)
        let raw = String(doc.id.drop { $0 != ":" }.dropFirst())
        switch doc.kind {
        case .vehicle: path.append(.vehicle(raw))
        case .weapon: path.append(.weapon(raw))
        case .mission: path.append(.mission(raw))
        case .cheat: path.append(.cheat(raw))
        case .trophy: path.append(.trophy(raw))
        case .challenge: path.append(.challenge(raw))
        case .clothing: path.append(.clothing(raw))
        case .beauty: path.append(.beauty(raw))
        case .article: path.append(.article(raw))
        case .money: path.append(.money)
        case .safe: path.append(.safes)
        case .entry:
            let parts = raw.split(separator: "/", maxSplits: 1).map(String.init)
            if parts.count == 2 { path.append(.entry(collection: parts[0], slug: parts[1])) }
        case .place:
            dismiss()
            store.showOnMap(placeID: raw)
        }
    }
}
