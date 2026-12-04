import SwiftUI
import ViceCityKit

struct DatabaseView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showSearch = false
    @State private var path: [Route] = []

    var body: some View {
        @Bindable var store = store
        NavigationStack(path: $path) {
            List {
                Section("Cataloghi") {
                    NavigationLink("Armi (\(store.weapons.count))") { WeaponsList() }
                    NavigationLink("Missioni (\(store.missions.count))") { MissionsList() }
                    NavigationLink("Trucchi (\(store.cheats.count))") { CheatsList() }
                    NavigationLink("Trofei (\(store.trophies.count))") { TrophiesList() }
                    NavigationLink("Sfide (\(store.challenges.count))") { ChallengesList() }
                }
                Section("App") {
                    NavigationLink("Fonti e aggiornamenti") { SourcesView() }
                    Toggle("Mostra spoiler", isOn: $store.showSpoilers)
                }
                Section {
                    Text("Vice City Companion è un progetto fan-made indipendente, non ufficiale e non affiliato a Rockstar Games o Take-Two Interactive. I progressi restano sul dispositivo.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Database")
            .globalSearchToolbar($showSearch)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Chiudi") { dismiss() } } }
            .routeDestinations()
            .vcScreen()
        }
    }
}

struct WeaponsList: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""
    var body: some View {
        let q = TextNormalizer.normalize(query)
        List(store.weapons.filter { q.isEmpty || TextNormalizer.normalize($0.name + " " + ($0.class ?? "")).contains(q) }) { w in
            NavigationLink(value: Route.weapon(w.id)) {
                VStack(alignment: .leading) {
                    Text(w.spoiler && !store.showSpoilers ? "Arma nascosta (spoiler)" : w.name)
                    Text([w.class.map(IT.weaponClass), w.price.map { "$\($0.formatted())" }].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .searchable(text: $query).navigationTitle("Armi").vcScreen()
    }
}

struct MissionsList: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List(store.missions) { m in
            NavigationLink(value: Route.mission(m.id)) {
                VStack(alignment: .leading) {
                    Text(m.spoiler && !store.showSpoilers ? "Missione nascosta (spoiler)" : m.name)
                    Text([m.order.map { "#\($0)" }, m.chapter.map(IT.chapter)].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Missioni").vcScreen()
    }
}

struct CheatsList: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List(store.cheats) { c in
            NavigationLink(value: Route.cheat(c.id)) {
                VStack(alignment: .leading) { Text(c.name); if let cat = c.category { Text(IT.cheatCategory(cat)).font(.caption).foregroundStyle(.secondary) } }
            }
        }
        .navigationTitle("Trucchi").vcScreen()
    }
}

struct TrophiesList: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        List(store.trophies) { t in
            NavigationLink(value: Route.trophy(t.id)) {
                VStack(alignment: .leading) {
                    Text(t.hidden && !store.showSpoilers ? "Trofeo nascosto" : t.name)
                    Text([t.grade.map(IT.trophyGrade), t.missable ? "mancabile" : nil].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Trofei").vcScreen()
    }
}

struct SourcesView: View {
    @Environment(AppStore.self) private var store
    @State private var keyDraft = ""
    @State private var cacheSize = "…"

    var body: some View {
        @Bindable var store = store
        List {
            Section("vice-city.app (facoltativo, serve una chiave personale)") {
                SecureField("Chiave API (mn_live_…)", text: $keyDraft).textContentType(.password).autocorrectionDisabled()
                HStack {
                    Button("Salva") { store.setViceCityKey(keyDraft); keyDraft = "" }.disabled(keyDraft.isEmpty)
                    if store.hasViceCityKey { Button("Rimuovi", role: .destructive) { store.setViceCityKey(nil) } }
                    Spacer()
                    Button { Task { await store.syncViceCity() } } label: {
                        if store.vcSyncing { ProgressView() } else { Text("Sincronizza") }
                    }
                    .disabled(!store.hasViceCityKey || store.vcSyncing)
                }
                .buttonStyle(.bordered)
                if let m = store.vcMessage { Text(m).font(.footnote) }
                ForEach(ViceCityCollection.syncOrder, id: \.self) { c in
                    let st = store.vcStates[c]
                    HStack {
                        Text(c.title).font(.footnote); Spacer()
                        Text(st?.complete == true ? "completa (\(st?.entries.count ?? 0))" : "\(st?.entries.count ?? 0)\(st?.total.map { "/\($0)" } ?? "")")
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                }
                Text("Non serve per usare l'app: tutto il resto funziona senza chiavi. Con il piano gratuito: 5 richieste al giorno, 25 voci per richiesta. La chiave sta nel Keychain, mai nel codice.").font(.caption2).foregroundStyle(.secondary)
            }
            Section("Cache immagini e mappa") {
                HStack { Text("Su disco"); Spacer(); Text(cacheSize).foregroundStyle(.secondary) }
                Button("Svuota cache immagini", role: .destructive) { Task { await store.images.clear(); cacheSize = "0 MB" } }
            }
            Section {
                Button {
                    Task { await store.refreshNow() }
                } label: {
                    HStack { Label("Aggiorna ora", systemImage: "arrow.clockwise"); Spacer(); if store.isRefreshing { ProgressView() } }
                }
                .disabled(store.isRefreshing)
                if let d = store.lastUpdate { Text("Ultimo aggiornamento riuscito: \(d.formatted(date: .abbreviated, time: .shortened))").font(.footnote) }
            }
            ForEach(SourceCatalog.sources) { s in
                Section {
                    let enabled = Binding(
                        get: { store.enabledSources.contains(s.id) },
                        set: { on in if on { store.enabledSources.insert(s.id) } else { store.enabledSources.remove(s.id) } })
                    if s.access == .linkOnly {
                        if let u = URL(string: s.homepage) { Link(destination: u) { Label(s.name + " — apri il sito", systemImage: "arrow.up.right.square") } }
                    } else if s.access == .apiKey {
                        Text(s.name).font(.headline)
                    } else {
                        Toggle(s.name, isOn: enabled)
                    }
                    Text(s.licence).font(.caption)
                    Text("Credito: \(s.attribution)").font(.caption).foregroundStyle(.secondary)
                    if let n = s.notes { Text(n).font(.caption).foregroundStyle(.secondary) }
                    ForEach(SourceCatalog.datasets.filter { $0.sourceID == s.id }) { ds in
                        let st = store.statuses[ds.id]
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ds.id).font(.caption.monospaced())
                            Text(store.outcomes[ds.id] ?? (st?.lastSuccess != nil ? "In cache" : "Mai scaricato")).font(.caption2)
                            if let t = st?.lastSuccess { Text("Ultimo successo: \(t.formatted(date: .abbreviated, time: .shortened))").font(.caption2).foregroundStyle(.secondary) }
                            if let e = st?.lastError { Text("Ultimo errore: \(e)").font(.caption2).foregroundStyle(VC.orange) }
                            if let u = st?.upstreamUpdated { Text("Versione fonte: \(u)").font(.caption2).foregroundStyle(.secondary) }
                        }
                    }
                } header: { Text(s.homepage).font(.caption2) }
            }
        }
        .navigationTitle("Fonti e aggiornamenti")
        .task { cacheSize = ByteCountFormatter.string(fromByteCount: Int64(await store.images.sizeOnDisk()), countStyle: .file) }
        .vcScreen()
    }
}
