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
                Section("Sfide") {
                    NavigationLink("Sfide (\(store.challenges.count))") { ChallengesList() }
                }
                Section {
                    Text("Le voci provengono da mappe della community: nessuna distinzione automatica tra \"confermato\" e \"ipotesi\" è disponibile nelle fonti importate, quindi l'app non classifica le teorie come fatti. Le note di casseforti ed easter egg sono coperte finché non le mostri.")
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

struct ChallengesList: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List(store.challenges) { c in
            NavigationLink(value: Route.challenge(c.id)) {
                VStack(alignment: .leading) {
                    Text(c.spoiler && !store.showSpoilers ? "Sfida nascosta (spoiler)" : c.name)
                    if let cat = c.category { Text(cat).font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
        .navigationTitle("Sfide").vcScreen()
    }
}
