import SwiftUI
import ViceCityKit

struct RootView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView(selection: $store.selectedTab) {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }.tag(AppTab.home)
            MapView().tabItem { Label("Mappa", systemImage: "map.fill") }.tag(AppTab.map)
            GarageView().tabItem { Label("Garage", systemImage: "car.fill") }.tag(AppTab.garage)
            CharactersView().tabItem { Label("Personaggi", systemImage: "person.2.fill") }.tag(AppTab.characters)
            ExploreView().tabItem { Label("Esplora", systemImage: "sparkles") }.tag(AppTab.explore)
        }
        .toolbarBackground(.ultraThinMaterial, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

/// Destinazioni di navigazione condivise da tutte le sezioni (ricerca, schede, collegamenti).
enum Route: Hashable {
    case vehicle(String), weapon(String), mission(String), cheat(String), trophy(String), challenge(String)
    case place(String)
    case placeList(title: String, categories: [String])
    case entry(collection: String, slug: String)
    case vcList(collection: String, character: String?)
    case hub(String), article(String)
    case chapters, chapter(Int), money, robberies, safes
    case clothing(String), clothingList(who: String), beauty(String), beautyList(who: String, kinds: [String], title: String), build(String)
}

extension View {
    func routeDestinations() -> some View {
        navigationDestination(for: Route.self) { RouteView(route: $0) }
    }

    /// Pulsante ricerca globale sempre disponibile nella barra superiore.
    func globalSearchToolbar(_ present: Binding<Bool>) -> some View {
        toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { present.wrappedValue = true } label: { Image(systemName: "magnifyingglass") }
                    .accessibilityLabel("Cerca")
            }
        }
        .sheet(isPresented: present) { GlobalSearchView() }
    }
}

struct RouteView: View {
    @Environment(AppStore.self) private var store
    let route: Route

    var body: some View {
        switch route {
        case .chapters: ChaptersView()
        case .chapter(let n): ChapterDetailView(number: n)
        case .money: MoneyView()
        case .robberies: RobberiesView()
        case .safes: SafesView()
        case .hub(let section): HubListView(section: section)
        case .article(let id): HubArticleView(id: id)
        case .clothing(let slug): ClothingDetailView(slug: slug)
        case .clothingList(let who): ClothingListView(who: Protagonist(rawValue: who) ?? .lucia)
        case .beauty(let id): BeautyDetailView(id: id)
        case .beautyList(let who, let kinds, let title):
            BeautyListView(who: Protagonist(rawValue: who) ?? .lucia, kinds: kinds.compactMap(BeautyKind.init(rawValue:)), title: title)
        case .build(let id): BuildDetailView(id: id)
        case .vehicle(let id):
            if let v = store.vehicles.first(where: { $0.id == id }) { VehicleDetailView(vehicle: v) } else { MissingView() }
        case .weapon(let id):
            if let w = store.weapons.first(where: { $0.id == id }) { WeaponDetailView(weapon: w) } else { MissingView() }
        case .mission(let id):
            if let m = store.missions.first(where: { $0.id == id }) {
                InfoDetailView(key: "mission:\(m.id)", title: m.name, spoiler: m.spoiler, provenance: m.provenance, doneLabel: "Completata", rows: [
                    ("Capitolo", m.chapter.map(IT.chapter)), ("Protagonista", IT.protagonist(m.protagonist)),
                    ("Ordine", m.order.map(String.init)), ("Sintesi", m.summary)])
            } else { MissingView() }
        case .cheat(let id):
            if let c = store.cheats.first(where: { $0.id == id }) {
                InfoDetailView(key: "cheat:\(c.id)", title: c.name, spoiler: c.spoiler, provenance: c.provenance, doneLabel: "Provato", rows: [
                    ("Categoria", c.category.map(IT.cheatCategory)), ("Effetto", c.effect), ("Input", c.inputs), ("Tieni premuto", c.hold),
                    ("Numero telefono", c.phoneNumber), ("Piattaforme", c.platforms),
                    ("Disattiva trofei", c.disablesTrophies ? "Sì" : "No"), ("Disattiva salvataggio", c.disablesSaving ? "Sì" : "No")])
            } else { MissingView() }
        case .trophy(let id):
            if let t = store.trophies.first(where: { $0.id == id }) {
                InfoDetailView(key: "trophy:\(t.id)", title: t.name, spoiler: t.spoiler, provenance: t.provenance, doneLabel: "Ottenuto", rows: [
                    ("Descrizione", t.description), ("Grado", t.grade.map(IT.trophyGrade)), ("Gamerscore", t.gamerscore.map(String.init)),
                    ("Nascosto", t.hidden ? "Sì" : "No"), ("Mancabile", t.missable ? "Sì" : "No")])
            } else { MissingView() }
        case .challenge(let id):
            if let c = store.challenges.first(where: { $0.id == id }) {
                InfoDetailView(key: "challenge:\(c.id)", title: c.name, spoiler: c.spoiler, provenance: c.provenance, doneLabel: "Completata", rows: [
                    ("Categoria", c.category.map(IT.challengeCategory)), ("Requisito", c.requirement),
                    ("Obiettivo", c.target.map { String(format: "%g", $0) }),
                    ("Mancabile", c.missable ? "Sì" : "No"), ("Facile", c.quickWin ? "Sì" : "No")])
            } else { MissingView() }
        case .place(let id):
            if let p = store.place(id) { PlaceDetailView(place: p) } else { MissingView() }
        case .placeList(let title, let cats):
            PlaceListView(title: title, categories: Set(cats))
        case .entry(let collection, let slug):
            if let c = ViceCityCollection(rawValue: collection), let e = store.entry(collection: collection, slug: slug) {
                VCEntryDetailView(entry: e, collection: c)
            } else { MissingView() }
        case .vcList(let collection, let character):
            if let c = ViceCityCollection(rawValue: collection) { VCListView(collection: c, character: character) } else { MissingView() }
        }
    }
}

struct MissingView: View {
    var body: some View {
        ContentUnavailableView("Elemento non disponibile", systemImage: "questionmark.folder",
                               description: Text("Il dato non è presente nella cache locale. Aggiorna i database dalla sezione Fonti."))
    }
}
