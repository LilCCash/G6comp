import SwiftUI
import ViceCityKit

struct ExploreView: View {
    @Environment(AppStore.self) private var store
    @State private var showSearch = false
    @State private var path: [Route] = []

    private struct Section_: Identifiable { var id: String { title }; var title: String; var icon: String; var slugs: [String] }

    private let sections: [Section_] = [
        .init(title: "Easter egg e segreti", icon: "sparkles", slugs: ["easter-eggs", "sights"]),
        .init(title: "Denaro e loot", icon: "banknote", slugs: ["safes", "banks", "jewelry-stores", "pawn-shops", "payday-loans", "towable-atms", "illegal-operations", "criminal-compounds"]),
        .init(title: "Collezionabili", icon: "square.stack.3d.up", slugs: ["meteorites", "cocaine-flamingos", "scoop-containers", "doubloons", "ahol-street-art", "murals", "underwater", "waink-scans", "reading", "style-magazines", "tattoo-magazines", "luxury-watches", "book-swaps", "playlists", "kenton-treasures", "meditations"]),
        .init(title: "Acrobazie e gare", icon: "figure.run", slugs: ["stunt-jumps", "under-the-bridge", "knife-flights", "base-jumps", "drone-races", "races", "race-challenges"]),
        .init(title: "Attività", icon: "gamecontroller", slugs: ["random-events", "basketball", "pool", "arcade", "fishing", "shooting-ranges", "gyms", "golf", "mini-golf", "car-meets"])
    ]

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    NavigationLink(value: Route.chapters) { Label("Capitoli e perdibili", systemImage: "exclamationmark.triangle") }
                    NavigationLink(value: Route.money) { Label("Fare soldi", systemImage: "dollarsign.circle") }
                    NavigationLink(value: Route.robberies) { Label("Rapine", systemImage: "banknote") }
                    NavigationLink(value: Route.safes) { Label("Casseforti e codici", systemImage: "lock.rectangle") }
                } header: {
                    Label("Soldi, rapine e storia", systemImage: "dollarsign.arrow.circlepath").font(.vcTitle(14)).foregroundStyle(VC.sunset)
                }
                ForEach(sections) { s in
                    Section {
                        ForEach(store.categories.filter { s.slugs.contains($0.slug) }) { c in
                            NavigationLink(value: Route.placeList(title: c.name, categories: [c.slug])) {
                                HStack { Text(c.name); Spacer(); Text("\(c.count)").foregroundStyle(.secondary) }
                            }
                        }
                    } header: {
                        Label(s.title, systemImage: s.icon).font(.vcTitle(14)).foregroundStyle(VC.sunset)
                    }
                }
                Section {
                    hubLink("secrets", "Easter egg e segreti riportati")
                    hubLink("money", "Soldi e rapine: guide")
                    hubLink("properties", "Proprietà e garage: guide")
                } header: {
                    Label("Guide con stato (GTA6Help)", systemImage: "doc.text.magnifyingglass").font(.vcTitle(14)).foregroundStyle(VC.sunset)
                }
                if store.hasViceCityKey || ViceCityCollection.allCases.contains(where: { !store.entries($0).isEmpty }) {
                    Section {
                        ForEach([ViceCityCollection.secrets, .heists, .codes, .fences], id: \.self) { c in
                            NavigationLink(value: Route.vcList(collection: c.rawValue, character: nil)) {
                                HStack { Text(c.title); Spacer(); Text("\(store.entries(c).count)\(store.vcStates[c]?.total.map { "/\($0)" } ?? "")").foregroundStyle(.secondary) }
                            }
                        }
                    } header: {
                        Label("Segreti, rapine e codici (vice-city.app, facoltativo)", systemImage: "lock.open").font(.vcTitle(14)).foregroundStyle(VC.sunset)
                    }
                }
                Section("Sfide") {
                    NavigationLink("Sfide (\(store.challenges.count))") { ChallengesList() }
                }
                Section {
                    Text("Per i segreti di vice-city.app lo stato è indicato (confermato nel gioco, Rockstar, trailer, community). I punti delle mappe community non hanno uno stato: non sono presentati come fatti verificati. Note, codici e spoiler restano coperti finché non li mostri.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Esplora")
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .vcScreen()
        }
    }
}

extension ExploreView {
    @ViewBuilder fileprivate func hubLink(_ section: String, _ title: String) -> some View {
        NavigationLink(value: Route.hub(section)) {
            HStack { Text(title); Spacer(); Text("\(store.hub[section]?.count ?? 0)").foregroundStyle(.secondary) }
        }
    }
}

struct ChallengesList: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List(store.challenges) { c in
            NavigationLink(value: Route.challenge(c.id)) {
                VStack(alignment: .leading) {
                    Text(c.spoiler && !store.showSpoilers ? "Sfida nascosta (spoiler)" : c.name)
                    if let cat = c.category { Text(IT.challengeCategory(cat)).font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
        .navigationTitle("Sfide").vcScreen()
    }
}
