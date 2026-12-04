import SwiftUI
import ViceCityKit

enum Protagonist: String, CaseIterable, Identifiable {
    case jason = "Jason", lucia = "Lucia"
    var id: String { rawValue }
}

struct CharactersView: View {
    @Environment(AppStore.self) private var store
    @State private var who: Protagonist = .lucia
    @State private var showSearch = false
    @State private var path: [Route] = []

    private let clothing = ["casual-street", "sportswear", "formal", "souvenir-swimwear", "thrift", "footwear"]

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Picker("Personaggio", selection: $who) {
                    ForEach(Protagonist.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).listRowBackground(Color.clear)

                Section("Negozi per \(who.rawValue)") {
                    ForEach(store.categories.filter { clothing.contains($0.slug) }) { c in
                        NavigationLink(value: Route.placeList(title: c.name, categories: [c.slug])) {
                            HStack { Text(c.name); Spacer(); Text("\(c.count)").foregroundStyle(.secondary) }
                        }
                    }
                    link("Barbieri", "barbers"); link("Tatuatori", "tattoos")
                }

                Section("Catalogo estetico") {
                    Text("Acconciature, barbe, trucco, abiti, scarpe e tatuaggi di \(who.rawValue) non sono ancora disponibili come dati scaricabili: GTA Town mostra 1.467 capi solo sul sito (non nei file pubblici) e vice-city.app (Outfits) richiede una chiave API con limite di 5 richieste al giorno. Nessun dato è stato inventato; la sezione si popola quando una fonte è integrata (vedi DATA_SOURCES.md).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Personaggi")
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .vcScreen()
        }
    }

    @ViewBuilder private func link(_ title: String, _ slug: String) -> some View {
        let count = store.categories.first { $0.slug == slug }?.count
        NavigationLink(value: Route.placeList(title: title, categories: [slug])) {
            HStack { Text(title); Spacer(); if let count { Text("\(count)").foregroundStyle(.secondary) } }
        }
    }
}
