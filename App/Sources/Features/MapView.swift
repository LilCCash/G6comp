import SwiftUI
import ViceCityKit

/// Mappa interattiva in coordinate di gioco (metri). Nessun MapKit: le coordinate GTA non sono GPS.
/// Base: immagini di api.gtadb.org/staticmap scaricate a richiesta per l'area visibile e tenute in cache
/// (vedi DATA_SOURCES.md). I marker sono raggruppati in cluster nello spazio schermo.
struct MapView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.displayScale) private var displayScale
    @State private var center = GameCoordinate(x: -3600, y: 1100)
    @State private var scale = 0.03                  // pixel per metro
    @State private var dragOrigin: GameCoordinate?
    @State private var pinchOrigin: Double?
    @State private var size: CGSize = .zero
    @State private var layerPlaces: [MapPlace] = []
    @State private var selected: MapPlace?
    @State private var showLayers = false
    @State private var showSearch = false
    @State private var path: [Route] = []

    private struct Cluster { var point: CGPoint; var game: GameCoordinate; var count: Int; var place: MapPlace?; var color: Color }

    // Tile della mappa base (api.gtadb.org/staticmap), scaricati e messi in cache solo per l'area visibile.
    private var tileZoom: Int { MapTiles.zoom(forPixelsPerMetre: scale * displayScale * 0.75) }

    private var visibleRect: GameRect {
        let a = toGame(.zero, size), b = toGame(CGPoint(x: size.width, y: size.height), size)
        return GameRect(minX: a.x, minY: b.y, maxX: b.x, maxY: a.y)
    }

    private var wantedTiles: [TileID] {
        guard size.width > 0 else { return [] }
        let z = tileZoom, rect = visibleRect
        let list = (max(MapTiles.minZoom, z - 2)...z).flatMap { MapTiles.tiles(covering: rect, z: $0) }
        return Array(list.prefix(90))
    }

    var body: some View {
        let _ = store.tiles.version     // registra la dipendenza: ridisegna quando arriva un tile
        NavigationStack(path: $path) {
            GeometryReader { geo in
                ZStack {
                    Canvas { ctx, sz in draw(ctx, sz) }
                        .gesture(panAndZoom)
                        .onTapGesture(count: 1, coordinateSpace: .local) { handleTap($0) }
                    overlay
                }
                .task(id: wantedTiles) {
                    let wanted = wantedTiles
                    try? await Task.sleep(for: .milliseconds(150))      // debounce durante pan/zoom
                    guard !Task.isCancelled else { return }
                    store.tiles.request(wanted)
                }
                .onAppear { size = geo.size; fitLeonida(); rebuildLayers(); consumeRequest() }
                .onChange(of: geo.size) { _, new in size = new }
            }
            .background(VC.night)
            .navigationTitle("Mappa").navigationBarTitleDisplayMode(.inline)
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .sheet(isPresented: $showLayers) { LayersSheet().presentationDetents([.medium, .large]) }
            .sheet(item: $selected) { p in
                NavigationStack { PlaceDetailView(place: p).routeDestinations() }
                    .presentationDetents([.medium, .large])
            }
            .onChange(of: store.enabledCategories) { _, _ in rebuildLayers() }
            .onChange(of: store.places.count) { _, _ in rebuildLayers(); consumeRequest() }
            .onChange(of: store.mapRequest) { _, _ in consumeRequest() }
        }
    }

    // MARK: Trasformazioni

    private func toScreen(_ c: GameCoordinate, _ sz: CGSize) -> CGPoint {
        CGPoint(x: sz.width / 2 + (c.x - center.x) * scale, y: sz.height / 2 - (c.y - center.y) * scale)
    }

    private func toGame(_ p: CGPoint, _ sz: CGSize) -> GameCoordinate {
        GameCoordinate(x: center.x + (p.x - sz.width / 2) / scale, y: center.y - (p.y - sz.height / 2) / scale)
    }

    private func fitLeonida() {
        guard size.width > 0 else { return }
        let r = GameRect.leonida
        scale = min(size.width / (r.maxX - r.minX), size.height / (r.maxY - r.minY)) * 0.95
        center = GameCoordinate(x: (r.minX + r.maxX) / 2, y: (r.minY + r.maxY) / 2)
    }

    private func zoom(by factor: Double) { scale = min(max(scale * factor, 0.01), 2.0) }

    // MARK: Gesti

    private var panAndZoom: some Gesture {
        SimultaneousGesture(
            DragGesture(minimumDistance: 2)
                .onChanged { v in
                    let origin = dragOrigin ?? center
                    dragOrigin = origin
                    center = GameCoordinate(x: origin.x - v.translation.width / scale, y: origin.y + v.translation.height / scale)
                }
                .onEnded { _ in dragOrigin = nil },
            MagnifyGesture()
                .onChanged { v in
                    let base = pinchOrigin ?? scale
                    pinchOrigin = base
                    scale = min(max(base * v.magnification, 0.01), 2.0)
                }
                .onEnded { _ in pinchOrigin = nil })
    }

    private func handleTap(_ p: CGPoint) {
        let hit = clusters(size).min { hypot($0.point.x - p.x, $0.point.y - p.y) < hypot($1.point.x - p.x, $1.point.y - p.y) }
        guard let hit, hypot(hit.point.x - p.x, hit.point.y - p.y) < 30 else { return }
        if let place = hit.place { selected = place } else { center = hit.game; zoom(by: 2.5) }
    }

    // MARK: Cluster e disegno

    private func clusters(_ sz: CGSize) -> [Cluster] {
        guard sz.width > 0 else { return [] }
        let cell = 44.0
        var bins: [Int64: (sx: Double, sy: Double, gx: Double, gy: Double, n: Int, first: MapPlace)] = [:]
        let margin = 40.0
        for p in layerPlaces {
            let s = toScreen(p.coordinate, sz)
            guard s.x > -margin, s.x < sz.width + margin, s.y > -margin, s.y < sz.height + margin else { continue }
            let key = Int64((s.x / cell).rounded(.down)) << 32 | Int64(UInt32(truncatingIfNeeded: Int((s.y / cell).rounded(.down))))
            if var b = bins[key] {
                b.sx += s.x; b.sy += s.y; b.gx += p.coordinate.x; b.gy += p.coordinate.y; b.n += 1
                bins[key] = b
            } else {
                bins[key] = (sx: Double(s.x), sy: Double(s.y), gx: p.coordinate.x, gy: p.coordinate.y, n: 1, first: p)
            }
        }
        return bins.values.map { b in
            let n = Double(b.n)
            return Cluster(point: CGPoint(x: b.sx / n, y: b.sy / n), game: GameCoordinate(x: b.gx / n, y: b.gy / n), count: b.n,
                           place: b.n == 1 ? b.first : nil, color: VC.color(forGroup: b.first.group))
        }
    }

    private func drawTiles(_ ctx: GraphicsContext, _ sz: CGSize) {
        for t in wantedTiles {          // dal livello più basso al più alto: i dettagli coprono la base
            guard let img = store.tiles.images[t] else { continue }
            let b = MapTiles.bounds(of: t)
            let p0 = toScreen(GameCoordinate(x: b.minX, y: b.maxY), sz), p1 = toScreen(GameCoordinate(x: b.maxX, y: b.minY), sz)
            let rect = CGRect(x: p0.x - 0.5, y: p0.y - 0.5, width: p1.x - p0.x + 1, height: p1.y - p0.y + 1)
            guard rect.intersects(CGRect(origin: .zero, size: sz)) else { continue }
            ctx.draw(Image(uiImage: img), in: rect)
        }
    }

    private func draw(_ ctx: GraphicsContext, _ sz: CGSize) {
        drawTiles(ctx, sz)
        // Griglia ogni 1000 m e confini di Leonida
        var grid = Path()
        let topLeft = toGame(.zero, sz), bottomRight = toGame(CGPoint(x: sz.width, y: sz.height), sz)
        var gx = (topLeft.x / 1000).rounded(.up) * 1000
        while gx <= bottomRight.x { let x = toScreen(GameCoordinate(x: gx, y: 0), sz).x; grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: sz.height)); gx += 1000 }
        var gy = (bottomRight.y / 1000).rounded(.up) * 1000
        while gy <= topLeft.y { let y = toScreen(GameCoordinate(x: 0, y: gy), sz).y; grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: sz.width, y: y)); gy += 1000 }
        ctx.stroke(grid, with: .color(VC.anthracite.opacity(0.5)), lineWidth: 0.5)

        let r = GameRect.leonida
        let a = toScreen(GameCoordinate(x: r.minX, y: r.maxY), sz), b = toScreen(GameCoordinate(x: r.maxX, y: r.minY), sz)
        let bounds = Path(roundedRect: CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y), cornerRadius: 12)
        if store.tiles.images.isEmpty {   // senza tile (offline, mai scaricati): sfondo neutro
            ctx.fill(bounds, with: .linearGradient(Gradient(colors: [VC.ocean.opacity(0.18), VC.purple.opacity(0.12)]), startPoint: a, endPoint: b))
        }
        ctx.stroke(bounds, with: .color(VC.pink.opacity(0.5)), lineWidth: 1.2)

        for c in clusters(sz) {
            let radius: CGFloat = c.count == 1 ? 6 : min(12 + CGFloat(c.count).squareRoot() * 2, 26)
            let rect = CGRect(x: c.point.x - radius, y: c.point.y - radius, width: radius * 2, height: radius * 2)
            ctx.fill(Path(ellipseIn: rect.insetBy(dx: -3, dy: -3)), with: .color(c.color.opacity(0.25)))
            ctx.fill(Path(ellipseIn: rect), with: .color(c.color))
            ctx.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.8)), lineWidth: 1)
            if c.count > 1 {
                ctx.draw(Text("\(c.count)").font(.system(size: 11, weight: .heavy)).foregroundStyle(.black), at: c.point)
            }
        }
    }

    // MARK: Interfaccia flottante

    private var overlay: some View {
        VStack {
            HStack {
                Text("\(MapTiles.attribution) · \(layerPlaces.count) luoghi attivi")
                    .font(.caption2).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                Spacer()
            }
            .padding(.horizontal).padding(.top, 6)
            Spacer()
            HStack {
                Spacer()
                VStack(spacing: 10) {
                    floating("square.3.layers.3d") { showLayers = true }
                    floating("plus") { zoom(by: 1.6) }
                    floating("minus") { zoom(by: 1 / 1.6) }
                    floating("scope") { fitLeonida() }
                }
            }
            .padding()
        }
    }

    private func floating(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline).frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().strokeBorder(VC.pink.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: Livelli e richieste

    private func rebuildLayers() {
        layerPlaces = store.places(inCategories: store.enabledCategories)
    }

    private func consumeRequest() {
        guard let req = store.mapRequest, size.width > 0 else { return }
        rebuildLayers()
        if let id = req.placeID, let p = store.place(id) {
            center = p.coordinate; scale = 0.4; selected = p
        } else if let f = req.focus {
            center = f; scale = 0.4
        } else if !req.categories.isEmpty {
            let pts = store.places(inCategories: Set(req.categories)).map(\.coordinate)
            if let minX = pts.map(\.x).min(), let maxX = pts.map(\.x).max(), let minY = pts.map(\.y).min(), let maxY = pts.map(\.y).max() {
                center = GameCoordinate(x: (minX + maxX) / 2, y: (minY + maxY) / 2)
                scale = min(max(min(size.width / max(maxX - minX, 200), size.height / max(maxY - minY, 200)) * 0.8, 0.01), 0.5)
            }
        }
        store.mapRequest = nil
    }
}

struct LayersSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private var groups: [(String, [(slug: String, name: String, count: Int)])] {
        var byGroup: [String: [(String, String, Int)]] = [:]
        var known = Set<String>()
        for c in store.categories { byGroup[c.group, default: []].append((c.slug, c.name, c.count)); known.insert(c.slug) }
        // categorie importate da altre fonti (es. GTA Town) non presenti in categories.json
        var extra: [String: (String, Int)] = [:]
        for p in store.places where !known.contains(p.categorySlug) {
            extra[p.categorySlug] = (p.categoryName, (extra[p.categorySlug]?.1 ?? 0) + 1)
        }
        for (slug, v) in extra { byGroup["GTA Town", default: []].append((slug, v.0, v.1)) }
        return byGroup.keys.sorted().map { g in (g, byGroup[g]!.sorted { $0.1 < $1.1 }.map { (slug: $0.0, name: $0.1, count: $0.2) }) }
    }

    var body: some View {
        NavigationStack {
            List {
                if store.places.isEmpty {
                    ContentUnavailableView("Nessun dato mappa", systemImage: "icloud.slash",
                                           description: Text("Connettiti per scaricare i luoghi: poi restano disponibili offline."))
                }
                ForEach(groups, id: \.0) { group, cats in
                    Section(group) {
                        ForEach(cats, id: \.slug) { c in
                            Toggle(isOn: Binding(
                                get: { store.enabledCategories.contains(c.slug) },
                                set: { on in if on { store.enabledCategories.insert(c.slug) } else { store.enabledCategories.remove(c.slug) } }
                            )) {
                                HStack { Text(c.name); Spacer(); Text("\(c.count)").font(.caption).foregroundStyle(.secondary) }
                            }
                            .tint(VC.color(forGroup: group))
                        }
                    }
                }
            }
            .navigationTitle("Livelli")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fine") { dismiss() } } }
            .vcScreen()
        }
    }
}
