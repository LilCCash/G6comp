import SwiftUI
import ViceCityKit

struct GarageView: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""
    @State private var classFilter: String?
    @State private var showSearch = false
    @State private var path: [Route] = []

    private var classes: [String] { Array(Set(store.vehicles.compactMap(\.class))).sorted() }

    private var items: [Vehicle] {
        let q = TextNormalizer.normalize(query)
        return store.vehicles.filter { v in
            (classFilter == nil || v.class == classFilter) &&
            (q.isEmpty || TextNormalizer.normalize([v.name, v.manufacturer, v.class, v.realLife].compactMap { $0 }.joined(separator: " ")).contains(q))
        }
        .sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if store.vehicles.isEmpty {
                    ContentUnavailableView("Garage vuoto", systemImage: "car.side",
                                           description: Text("Scarica i dati dalla sezione Database › Fonti e aggiornamenti."))
                }
                ForEach(items) { v in
                    NavigationLink(value: Route.vehicle(v.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(v.spoiler && !store.showSpoilers ? "Veicolo nascosto (spoiler)" : v.name).font(.body.weight(.semibold))
                            Text([v.manufacturer, v.class, v.price.map { "$\($0.formatted())" }].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "Cerca nel garage (es. Pfister Growler)")
            .navigationTitle("Garage")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Tutte le classi") { classFilter = nil }
                        ForEach(classes, id: \.self) { c in Button(c) { classFilter = c } }
                    } label: { Label(classFilter ?? "Classe", systemImage: "line.3.horizontal.decrease.circle") }
                }
            }
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .vcScreen()
        }
    }
}
