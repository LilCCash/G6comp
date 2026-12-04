import SwiftUI
import ViceCityKit

enum Hero: String, CaseIterable, Identifiable {
    case jason = "Jason", lucia = "Lucia"
    var id: String { rawValue }
}

struct CharactersView: View {
    @Environment(AppStore.self) private var store
    @State private var who: Hero = .lucia
    @State private var showSearch = false
    @State private var path: [Route] = []

    private let clothing = ["casual-street", "sportswear", "formal", "souvenir-swimwear", "thrift", "footwear"]

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Picker("Personaggio", selection: $who) {
                    ForEach(Hero.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented).listRowBackground(Color.clear)

                let me = Protagonist(rawValue: who.rawValue.lowercased()) ?? .lucia
                Section("Abbigliamento") {
                    NavigationLink(value: Route.clothingList(who: me.rawValue)) {
                        HStack { Text("Catalogo capi, colori e prezzi"); Spacer(); Text("\(store.clothing.filter { $0.fits(me) }.count)").foregroundStyle(.secondary) }
                    }
                    ForEach(store.categories.filter { clothing.contains($0.slug) }) { c in
                        NavigationLink(value: Route.placeList(title: c.name, categories: [c.slug])) {
                            HStack { Text("Negozi: \(c.name)"); Spacer(); Text("\(c.count)").foregroundStyle(.secondary) }
                        }
                    }
                }

                Section("Capelli, barba e tatuaggi") {
                    beautyLink("Acconciature", me, [.hairstyle, .creative])
                    beautyLink("Colori capelli", me, [.hairColour])
                    beautyLink("Barba e baffi", me, [.facialHair, .facialColour])
                    beautyLink("Tatuaggi", me, [.tattoo])
                    link("Barbieri e parrucchieri sulla mappa", "barbers"); link("Studi di tatuaggi sulla mappa", "tattoos")
                }

                if store.hasViceCityKey || !store.entries(.outfits).isEmpty {
                    Section("Outfit e negozi (vice-city.app, facoltativo)") {
                        NavigationLink(value: Route.vcList(collection: ViceCityCollection.outfits.rawValue, character: who.rawValue)) {
                            HStack { Text("Outfit di \(who.rawValue)"); Spacer(); Text("\(store.entries(.outfits).count)").foregroundStyle(.secondary) }
                        }
                        NavigationLink(value: Route.vcList(collection: ViceCityCollection.clothingStores.rawValue, character: nil)) {
                            HStack { Text("Negozi di abbigliamento"); Spacer(); Text("\(store.entries(.clothingStores).count)").foregroundStyle(.secondary) }
                        }
                    }
                }

                Section {
                    Text("Capi: \(StyleCredits.clothing). Capelli e tatuaggi: \(StyleCredits.beauty). Scaricati al primo avvio e conservati in cache.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Personaggi")
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .vcScreen()
        }
    }

    @ViewBuilder private func beautyLink(_ title: String, _ me: Protagonist, _ kinds: [BeautyKind]) -> some View {
        let n = store.beauty.filter { kinds.contains($0.kind) && $0.fits(me) }.count
        NavigationLink(value: Route.beautyList(who: me.rawValue, kinds: kinds.map(\.rawValue), title: title)) {
            HStack { Text(title); Spacer(); Text("\(n)").foregroundStyle(.secondary) }
        }
    }

    @ViewBuilder private func link(_ title: String, _ slug: String) -> some View {
        let count = store.categories.first { $0.slug == slug }?.count
        NavigationLink(value: Route.placeList(title: title, categories: [slug])) {
            HStack { Text(title); Spacer(); if let count { Text("\(count)").foregroundStyle(.secondary) } }
        }
    }
}
