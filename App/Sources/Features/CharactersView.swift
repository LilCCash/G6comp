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

                Section("Outfit e negozi (vice-city.app)") {
                    NavigationLink(value: Route.vcList(collection: ViceCityCollection.outfits.rawValue, character: who.rawValue)) {
                        HStack { Text("Outfit di \(who.rawValue)"); Spacer(); Text("\(store.entries(.outfits).count)").foregroundStyle(.secondary) }
                    }
                    NavigationLink(value: Route.vcList(collection: ViceCityCollection.clothingStores.rawValue, character: nil)) {
                        HStack { Text("Negozi di abbigliamento"); Spacer(); Text("\(store.entries(.clothingStores).count)").foregroundStyle(.secondary) }
                    }
                    if !store.hasViceCityKey { Text("Servono la chiave gratuita di vice-city.app (Database › Fonti e aggiornamenti).").font(.footnote).foregroundStyle(.secondary) }
                }

                Section("Catalogo estetico") {
                    Text("Nessuna fonte consultata pubblica un catalogo completo di acconciature, barbe, trucco, tatuaggi o capi con prezzo (GTA Town mostra 1.467 capi solo sul sito, non nei file pubblici; vice-city.app elenca outfit e negozi, non ogni capo). L'app non inventa dati: mostra negozi, outfit e barbieri/tatuatori sulla mappa.")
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
