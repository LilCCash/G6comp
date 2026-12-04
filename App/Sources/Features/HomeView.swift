import SwiftData
import SwiftUI
import ViceCityKit

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @Query private var progress: [ProgressEntry]
    @State private var showSearch = false
    @State private var showDatabase = false
    @State private var path: [Route] = []

    private var favorites: [ProgressEntry] { progress.filter(\.favorite).sorted { $0.updatedAt > $1.updatedAt } }
    private var doneCount: Int { progress.filter(\.done).count }

    private let quick: [(String, String, [String])] = [
        ("Casseforti", "lock.shield", ["safes"]), ("Banche", "building.columns", ["banks"]),
        ("Officine", "wrench.and.screwdriver", ["mod-shops"]), ("Barbieri", "scissors", ["barbers"]),
        ("Tatuatori", "pencil.tip", ["tattoos"]), ("Easter egg", "sparkles", ["easter-eggs"])
    ]

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("VICE CITY\nCOMPANION").font(.vcTitle(34)).foregroundStyle(VC.sunset)

                    Button { showSearch = true } label: {
                        Label("Cerca veicoli, luoghi, armi, segreti…", systemImage: "magnifyingglass")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14).background(VC.panel, in: Capsule())
                            .overlay(Capsule().strokeBorder(VC.pink.opacity(0.5), lineWidth: 1))
                    }
                    .buttonStyle(.plain).foregroundStyle(.secondary)

                    Button { store.selectedTab = .map } label: {
                        ZStack(alignment: .bottomLeading) {
                            RoundedRectangle(cornerRadius: 20).fill(VC.sea)
                            VStack(alignment: .leading) {
                                Text("MAPPA DI LEONIDA").font(.vcTitle(20))
                                Text("\(store.places.count.formatted()) luoghi · filtri per categoria").font(.footnote)
                            }
                            .padding(16)
                        }
                        .frame(height: 120)
                    }
                    .buttonStyle(.plain)

                    SectionTitle("Accesso rapido")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(quick, id: \.0) { title, icon, cats in
                            Button { store.showOnMap(categories: cats) } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: icon).font(.title3).foregroundStyle(VC.dusk)
                                    Text(title).font(.caption.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 14).panel(glow: VC.pink)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    SectionTitle("I tuoi progressi")
                    HStack {
                        stat("\(doneCount)", "completati"); stat("\(favorites.count)", "preferiti")
                        stat("\(store.vehicles.count)", "veicoli")
                    }

                    if !favorites.isEmpty {
                        SectionTitle("Preferiti")
                        ForEach(favorites.prefix(5), id: \.key) { e in
                            Text(e.key.split(separator: ":", maxSplits: 1).last.map(String.init) ?? e.key)
                                .font(.footnote).frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.orange)
                        }
                    }

                    SectionTitle("Aggiornamenti")
                    VStack(alignment: .leading, spacing: 4) {
                        if let d = store.lastUpdate {
                            Text("Ultimo aggiornamento: \(d.formatted(date: .abbreviated, time: .shortened))").font(.footnote)
                        } else {
                            Text("Nessun dato ancora scaricato.").font(.footnote)
                        }
                        ForEach(store.recentChanges, id: \.self) { Text($0).font(.caption).foregroundStyle(VC.turquoise) }
                        if store.isRefreshing { ProgressView("Aggiornamento in corso…").font(.caption) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.turquoise)

                    Text("Progetto fan-made indipendente, non ufficiale e non affiliato a Rockstar Games o Take-Two Interactive.")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .globalSearchToolbar($showSearch)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showDatabase = true } label: { Image(systemName: "cylinder.split.1x2") }
                        .accessibilityLabel("Database e fonti")
                }
            }
            .sheet(isPresented: $showDatabase) { DatabaseView() }
            .routeDestinations()
            .refreshable { await store.refreshNow() }
            .vcScreen()
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack { Text(value).font(.vcTitle(24)); Text(label).font(.caption).foregroundStyle(.secondary) }
            .frame(maxWidth: .infinity).panel()
    }
}
