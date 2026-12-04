import SwiftUI
import SwiftData
import ViceCityKit

// MARK: Utilità

extension MapCategory {
    static let safeCodes = MapCategory(slug: "gtatown-safe-codes", name: "Casseforti con codice (GTA Town)", group: "Soldi e rapine", count: 0, sourceID: GTATown.sourceID)
    static let robberies = MapCategory(slug: "gtatown-robberies", name: "Rapine (GTA Town)", group: "Soldi e rapine", count: 0, sourceID: GTATown.sourceID)
}

/// Spunta rapida salvata in locale (stessa tabella dei progressi).
struct QuickTick: View {
    let key: String
    var label = "Fatto"
    @Environment(\.modelContext) private var context
    @Query private var entries: [ProgressEntry]

    init(key: String, label: String = "Fatto") {
        self.key = key; self.label = label
        _entries = Query(filter: #Predicate<ProgressEntry> { $0.key == key })
    }

    var body: some View {
        let on = entries.first?.done ?? false
        Button {
            let e = entries.first ?? { let n = ProgressEntry(key: key); context.insert(n); return n }()
            e.done.toggle(); e.doneAt = e.done ? Date() : nil; e.updatedAt = Date()
        } label: { Image(systemName: on ? "checkmark.circle.fill" : "circle").foregroundStyle(on ? VC.turquoise : .secondary).font(.title3) }
        .buttonStyle(.plain)
        .accessibilityLabel(label).accessibilityValue(on ? "sì" : "no")
    }
}

/// Pulsante "mostra sulla mappa" per un luogo GTA Town: risolve la posizione dall'API e apre la mappa.
struct TownMapButton: View {
    @Environment(AppStore.self) private var store
    let slug: String?
    let name: String
    var category: MapCategory = .robberies
    var note: String?
    @State private var busy = false
    @State private var failed = false

    var body: some View {
        if let slug {
            Button {
                busy = true; failed = false
                Task { failed = !(await store.showTownPlace(slug: slug, name: name, category: category, note: note)); busy = false }
            } label: {
                if busy { ProgressView() } else { Label(failed ? "Riprova" : "Mappa", systemImage: failed ? "wifi.exclamationmark" : "mappin.and.ellipse").font(.caption) }
            }
            .buttonStyle(.bordered).tint(failed ? VC.orange : VC.pink)
        }
    }
}

/// Elenco di punti guida con la prima parte in grassetto.
struct GuideBullets: View {
    let bullets: [GuideBullet]
    var body: some View {
        ForEach(Array(bullets.enumerated()), id: \.offset) { _, b in
            VStack(alignment: .leading, spacing: 2) {
                if let l = b.lead { Text(l).font(.footnote.weight(.semibold)) }
                if !b.text.isEmpty { Text(b.text).font(.footnote).foregroundStyle(.secondary) }
            }
        }
    }
}

/// Pulsante "Traduci" per un testo lungo (traduzione di sistema, iOS 17.4+).
struct TranslateAllButton: View {
    let text: String
    @State private var show = false
    var body: some View {
        if #available(iOS 17.4, *) {
            Button { show = true } label: { Image(systemName: "character.bubble") }
                .accessibilityLabel("Traduci in italiano")
                .translationPresentation(isPresented: $show, text: text)
        }
    }
}

struct GuideView: View {
    @Environment(AppStore.self) private var store
    let topic: String
    let title: String
    @State private var doc: GuideDoc?
    @State private var loaded = false

    static func plain(_ d: GuideDoc) -> String {
        ([d.answer].compactMap { $0 } + d.sections.flatMap { sec in [sec.title] + sec.bullets.map { [$0.lead, $0.text].compactMap { $0 }.joined(separator: ": ") } })
            .joined(separator: "\n")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let d = doc {
                    if let a = d.answer { Text(a).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading).panel(glow: VC.orange) }
                    ForEach(d.sections) { sec in
                        VStack(alignment: .leading, spacing: 8) { SectionTitle(sec.title); GuideBullets(bullets: sec.bullets) }
                            .frame(maxWidth: .infinity, alignment: .leading).panel(glow: sec.title.localizedCaseInsensitiveContains("missable") || sec.title.localizedCaseInsensitiveContains("no return") ? VC.coral : VC.purple)
                    }
                    if !d.faq.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle("Domande frequenti")
                            ForEach(d.faq, id: \.q) { f in DisclosureGroup(f.q) { Text(f.a).font(.footnote).foregroundStyle(.secondary) }.font(.subheadline) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).panel()
                    }
                    if let u = d.url.flatMap(URL.init(string:)) { Link(destination: u) { Label("Source: gtatown.com", systemImage: "link").font(.footnote) } }
                    if let up = d.updated { Text("Aggiornata: \(up)").font(.caption2).foregroundStyle(.secondary) }
                } else if !loaded { ProgressView().frame(maxWidth: .infinity) }
                else { MissingData(store.enabledSources.contains("gtatown-style") ? "Guida non disponibile (rete assente e nessuna copia in cache)." : "Fonte GTA Town spenta: attivala in Database › Fonti.") }
            }
            .padding()
        }
        .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
        .toolbar { if let d = doc { ToolbarItem(placement: .topBarTrailing) { TranslateAllButton(text: Self.plain(d)) } } }
        .task { doc = await store.guide(topic: topic); loaded = true }
        .vcScreen()
    }
}

// MARK: Soldi

struct MoneyView: View {
    @Environment(AppStore.self) private var store
    @State private var chapter = 0   // 0 = tutti

    private var items: [MoneyMethod] { store.money.filter { chapter == 0 || $0.chapterNumber == chapter }.sorted { $0.rank < $1.rank } }

    var body: some View {
        List {
            Picker("Capitolo", selection: $chapter) {
                Text("Tutti").tag(0)
                ForEach(1...4, id: \.self) { Text("Cap. \($0)").tag($0) }
            }
            .pickerStyle(.segmented).listRowBackground(Color.clear)
            Section {
                ForEach(items) { m in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(m.rank). \(m.name)").font(.subheadline.weight(.semibold))
                            Spacer(); Text(IT.pay(m.pay)).font(.footnote.monospacedDigit()).foregroundStyle(VC.turquoise)
                        }
                        TranslatableText(text: m.detail, font: .caption)
                        Text(IT.chapter(m.chapter)).font(.caption2).foregroundStyle(VC.orange)
                    }
                }
            } footer: { Text("Compensi riportati per ogni tentativo. Source: gtatown.com. Attenzione: la storia azzera i contanti a fine capitolo 1 (vedi Capitoli).") }
            Section("Guide su soldi e rapine") {
                ForEach(GTATownStory.guideTopics.filter { !$0.topic.hasPrefix("chapter") }, id: \.topic) { g in
                    NavigationLink(g.title) { GuideView(topic: g.topic, title: g.title) }
                }
            }
            Section { Link(destination: URL(string: "https://gtatown.com/money")!) { Label("Tutti i metodi su gtatown.com", systemImage: "arrow.up.right.square") } }
        }
        .overlay { if store.money.isEmpty { MissingData("L'elenco si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle("Fare soldi").vcScreen()
    }
}

// MARK: Capitoli e perdibili

struct ChaptersView: View {
    @Environment(AppStore.self) private var store
    static let titles = [1: "Just Like Paradise", 2: "Paradise Lost", 3: "Tits Ass Drug Money", 4: "Vice City, Baby", 5: "Top of the World, Ma"]

    var body: some View {
        List {
            Section {
                ForEach(1...5, id: \.self) { n in
                    NavigationLink(value: Route.chapter(n)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Capitolo \(n): \(Self.titles[n] ?? "")")
                            Text("\(store.missables.filter { $0.chapter == n }.count) perdibili · \(store.money.filter { $0.chapterNumber == n }.count) metodi per i soldi")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                let timers = store.missables.filter { $0.chapter == 0 }
                if !timers.isEmpty {
                    NavigationLink(value: Route.chapter(0)) { Text("In qualsiasi capitolo (a tempo)") }
                }
            } footer: { Text("Guida passo per passo ai loot e agli eventi che vanno persi proseguendo nella storia. Source: gtatown.com.") }
            Section("Altre guide") {
                NavigationLink("Guida ai capitoli") { GuideView(topic: "chapter-guide", title: "Guida ai capitoli") }
                NavigationLink("Dopo la storia") { GuideView(topic: "after-the-story", title: "Dopo la storia") }
                NavigationLink("Cosa comprare per primo") { GuideView(topic: "what-to-buy-first", title: "Cosa comprare per primo") }
            }
        }
        .navigationTitle("Capitoli e perdibili").vcScreen()
    }
}

struct ChapterDetailView: View {
    @Environment(AppStore.self) private var store
    let number: Int

    private var missables: [Missable] { store.missables.filter { $0.chapter == number } }

    var body: some View {
        List {
            if !missables.isEmpty {
                Section {
                    ForEach(missables.filter { !$0.hidden }) { m in
                        HStack(alignment: .top) {
                            QuickTick(key: "missable:\(m.id)", label: "Preso")
                            VStack(alignment: .leading, spacing: 3) {
                                Text(m.title).font(.subheadline.weight(.semibold))
                                TranslatableText(text: m.detail)
                                if let mission = m.mission { Label("Entro: \(mission)", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(VC.coral) }
                            }
                        }
                    }
                    let hidden = missables.filter(\.hidden).count
                    if hidden > 0 {
                        Label("\(hidden) voci nascoste dal sito come spoiler: leggile sulla pagina originale", systemImage: "eye.slash").font(.footnote).foregroundStyle(.secondary)
                    }
                } header: { Text("Da prendere prima che chiudano") } footer: { Text("Le spunte sono solo tue, salvate sul dispositivo.") }
            }
            let methods = store.money.filter { $0.chapterNumber == number }
            if !methods.isEmpty {
                Section("Fare soldi in questo capitolo") {
                    ForEach(methods) { m in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack { Text(m.name).font(.subheadline.weight(.semibold)); Spacer(); Text(IT.pay(m.pay)).font(.footnote).foregroundStyle(VC.turquoise) }
                            TranslatableText(text: m.detail, font: .caption)
                        }
                    }
                }
            }
            if (1...3).contains(number) {
                Section { NavigationLink("Guida del capitolo \(number)") { GuideView(topic: "chapter-\(number)", title: "Capitolo \(number)") } }
            }
            if number > 0, let u = URL(string: "https://gtatown.com/walkthrough/chapter-\(number)") {
                Section { Link(destination: u) { Label("Walkthrough completo su gtatown.com", systemImage: "arrow.up.right.square") } }
            }
        }
        .navigationTitle(number == 0 ? "A tempo" : "Capitolo \(number)").vcScreen()
    }
}

// MARK: Rapine

struct RobberiesView: View {
    @Environment(AppStore.self) private var store
    @State private var county = "Tutte"

    private var counties: [String] { ["Tutte"] + Array(Set((store.robberies?.spots ?? []).map(\.county))).sorted() }

    var body: some View {
        List {
            if let idx = store.robberies {
                ForEach(idx.groups) { g in
                    Section(IT.phrase(g.title)) {
                        ForEach(g.rows) { r in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(r.name).font(.subheadline.weight(.semibold))
                                    if !r.details.isEmpty { Text(IT.phrase(r.details)).font(.caption).foregroundStyle(.secondary) }
                                    if !r.chips.isEmpty { Text(IT.phrase(r.chips.joined(separator: " · "))).font(.caption2).foregroundStyle(VC.orange) }
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    if let t = r.take { Text(t).font(.caption.monospacedDigit()).foregroundStyle(VC.turquoise) }
                                    TownMapButton(slug: r.mapSlug, name: r.name, category: .robberies)
                                }
                            }
                        }
                    }
                }
                Section {
                    Picker("Contea", selection: $county) { ForEach(counties, id: \.self) { Text(IT.phrase($0)).tag($0) } }
                    ForEach(idx.spots.filter { county == "Tutte" || $0.county == county }) { s in
                        HStack {
                            VStack(alignment: .leading) { Text(s.name).font(.subheadline); Text(IT.phrase(s.county)).font(.caption2).foregroundStyle(.secondary) }
                            Spacer(); TownMapButton(slug: s.slug, name: s.name, category: .robberies)
                        }
                    }
                } header: { Text("Tutte le rapine (\(idx.spots.count))") } footer: { Text("Banche, smash 'n' grab e prestiti. La posizione si scarica quando premi Mappa. Source: gtatown.com.") }
            }
            Section("Sulla mappa") {
                Button { store.showOnMap(categories: ["banks", "jewelry-stores", "pawn-shops", "payday-loans", "towable-atms", "illegal-operations", "criminal-compounds"]) } label: {
                    Label("Banche, gioiellerie, banchi dei pegni, ATM, covi", systemImage: "banknote")
                }
            }
            Section { NavigationLink("Casseforti e codici") { SafesView() } }
        }
        .overlay { if store.robberies == nil { MissingData("L'elenco si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle("Rapine").vcScreen()
    }
}

// MARK: Casseforti

struct SafesView: View {
    @Environment(AppStore.self) private var store
    @State private var revealed: Set<String> = []
    @State private var message: String?

    private var counties: [String] { Array(Set(store.safeCodes.map(\.county))).sorted() }
    private var mapSafes: [MapPlace] {
        store.places.filter { $0.categorySlug == "safes" && ($0.note ?? "").contains(where: \.isNumber) }
    }

    var body: some View {
        List {
            Section {
                Button {
                    let items: [(slug: String, name: String, note: String?)] = store.safeCodes.compactMap { s in
                        s.locationSlug.map { (slug: $0, name: s.name + " (cassaforte)", note: Optional(noteText(s))) }
                    }
                    Task { let n = await store.showAllTownPlaces(items, category: .safeCodes); message = n == 0 ? "Posizioni non disponibili: serve la rete la prima volta." : nil }
                } label: {
                    HStack { Label("Mostra tutte sulla mappa", systemImage: "map"); Spacer(); if store.pinning { ProgressView() } }
                }
                .disabled(store.pinning || store.safeCodes.isEmpty)
                if let m = message { Text(m).font(.footnote).foregroundStyle(VC.orange) }
                Text("Codici e indizi sono coperti: toccali per mostrarli (o attiva Mostra spoiler in Database).").font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(counties, id: \.self) { c in
                Section(IT.phrase(c)) {
                    ForEach(store.safeCodes.filter { $0.county == c }) { s in safeRow(s) }
                }
            }
            if !store.safeCodes.isEmpty {
                Section { Label("8 casseforti di storia sono nascoste dal sito come spoiler: non ci sono nei dati pubblici.", systemImage: "eye.slash").font(.footnote).foregroundStyle(.secondary) }
            }
            if !mapSafes.isEmpty {
                Section {
                    ForEach(mapSafes) { p in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.area ?? "Cassaforte").font(.subheadline)
                                Text(reveal(p.id) ? (p.note ?? "") : "Codice nascosto").font(.footnote.monospaced()).foregroundStyle(.secondary)
                            }
                            .onTapGesture { revealed.insert(p.id) }
                            Spacer()
                            Button { store.showOnMap(placeID: p.id) } label: { Label("Mappa", systemImage: "mappin.and.ellipse").font(.caption) }.buttonStyle(.bordered).tint(VC.pink)
                        }
                    }
                } header: { Text("Dalle mappe community (\(mapSafes.count) con codice)") } footer: { Text("Location data: GTAVIMap by jeanropke, via GTA6Help. Posizioni e codici segnalati dalla community.") }
            }
        }
        .overlay { if store.safeCodes.isEmpty && mapSafes.isEmpty { MissingData("L'elenco si scarica al primo avvio con rete e poi resta in cache.") } }
        .navigationTitle("Casseforti e codici").vcScreen()
    }

    private func reveal(_ id: String) -> Bool { store.showSpoilers || revealed.contains(id) }
    private func noteText(_ s: SafeCode) -> String { s.isRandom ? "Codice casuale" : "Codice: \(s.code)" + (s.clue.isEmpty ? "" : " — \(s.clue)") }

    @ViewBuilder private func safeRow(_ s: SafeCode) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(s.name).font(.subheadline.weight(.semibold))
                if s.unconfirmed { Text("non confermato").font(.caption2).padding(.horizontal, 6).padding(.vertical, 2).background(VC.orange.opacity(0.25), in: Capsule()).foregroundStyle(VC.orange) }
                Spacer()
                TownMapButton(slug: s.locationSlug, name: s.name + " (cassaforte)", category: .safeCodes, note: noteText(s))
            }
            Text(s.area).font(.caption).foregroundStyle(.secondary)
            if reveal(s.id) {
                Text(s.isRandom ? "Codice casuale a ogni partita" : s.code).font(.title3.monospaced().weight(.bold)).foregroundStyle(VC.turquoise)
                if !s.clue.isEmpty { Text(s.clue).font(.footnote).foregroundStyle(.secondary) }
            } else {
                Button { revealed.insert(s.id) } label: { Label("Mostra codice e indizio", systemImage: "eye").font(.footnote) }.buttonStyle(.bordered).tint(VC.purple)
            }
        }
        .padding(.vertical, 2)
    }
}
