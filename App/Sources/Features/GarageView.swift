import SwiftUI
import ViceCityKit

enum VehicleGlyph {
    static func symbol(_ type: String) -> String {
        switch type {
        case "car": "car.fill"; case "truck": "box.truck.fill"; case "motorcycle": "scooter"; case "boat": "sailboat.fill"; case "plane": "airplane"
        case "helicopter": "airplane.circle.fill"; case "bicycle": "bicycle"; case "military": "shield.fill"; default: "car.side.fill"
        }
    }
}

/// Foto del veicolo (solo quella dedicata di GTA Town, non per tutti) su fondo con il simbolo del tipo.
struct VehicleThumb: View {
    @Environment(AppStore.self) private var store
    let vehicle: Vehicle
    var aspect: CGFloat = 1.6
    var large = false

    var body: some View {
        let hidden = vehicle.spoiler && !store.showSpoilers
        ZStack {
            LinearGradient(colors: [VC.purple.opacity(0.55), VC.pink.opacity(0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
            Image(systemName: VehicleGlyph.symbol(vehicle.type)).font(.system(size: 30, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
            if !hidden { ThumbImage(urls: GTATownDetails.vehiclePhotoCandidates(slug: vehicle.slug, large: large)) }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .clipped()
    }
}

struct GarageView: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""
    @State private var typeFilter: String?
    @State private var classFilter: String?
    @State private var grid = true
    @State private var showSearch = false
    @State private var path: [Route] = []

    private var types: [String] { Array(Set(store.vehicles.map(\.type))).sorted { IT.vehicleType($0) < IT.vehicleType($1) } }
    private var classes: [String] {
        Array(Set(store.vehicles.filter { typeFilter == nil || $0.type == typeFilter }.compactMap(\.class))).sorted { IT.vehicleClass($0) < IT.vehicleClass($1) }
    }

    private var items: [Vehicle] {
        let q = TextNormalizer.normalize(query)
        return store.vehicles.filter { v in
            (typeFilter == nil || v.type == typeFilter) && (classFilter == nil || v.class == classFilter) &&
            (q.isEmpty || TextNormalizer.normalize([v.name, v.manufacturer, v.class, v.class.map(IT.vehicleClass), IT.vehicleType(v.type), v.realLife].compactMap { $0 }.joined(separator: " ")).contains(q))
        }
        .sorted { $0.name < $1.name }
    }

    private func title(_ v: Vehicle) -> String { v.spoiler && !store.showSpoilers ? "Veicolo nascosto (spoiler)" : v.name }
    private func subtitle(_ v: Vehicle) -> String {
        [v.manufacturer, v.class.map(IT.vehicleClass), v.price.map { "$\($0.formatted())" }].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        let list = items
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12, pinnedViews: []) {
                    chips
                    if store.vehicles.isEmpty {
                        ContentUnavailableView("Garage vuoto", systemImage: "car.side",
                                               description: Text("I veicoli si scaricano al primo avvio con rete e poi restano in cache."))
                    }
                    Text("\(list.count) veicoli").font(.caption).foregroundStyle(.secondary).padding(.horizontal)
                    if grid {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 12)], spacing: 12) {
                            ForEach(list) { v in
                                NavigationLink(value: Route.vehicle(v.id)) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        VehicleThumb(vehicle: v)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(title(v)).font(.footnote.weight(.bold)).lineLimit(1)
                                            Text(subtitle(v)).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
                                        }
                                        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(VC.purple.opacity(0.35), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    } else {
                        ForEach(list) { v in
                            NavigationLink(value: Route.vehicle(v.id)) {
                                HStack(spacing: 12) {
                                    VehicleThumb(vehicle: v).frame(width: 96).clipShape(RoundedRectangle(cornerRadius: 8))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(title(v)).font(.subheadline.weight(.bold)).lineLimit(1)
                                        Text(subtitle(v)).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    }
                                    Spacer(); Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                                }
                                .padding(.horizontal)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .searchable(text: $query, prompt: "Cerca nel garage (es. Pfister Growler, moto, SUV)")
            .navigationTitle("Garage")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { grid.toggle() } label: { Image(systemName: grid ? "list.bullet" : "square.grid.2x2") }
                        .accessibilityLabel(grid ? "Mostra elenco" : "Mostra foto")
                }
            }
            .globalSearchToolbar($showSearch)
            .routeDestinations()
            .vcScreen()
        }
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip("Tutti", symbol: "square.grid.2x2", on: typeFilter == nil) { typeFilter = nil; classFilter = nil }
                    ForEach(types, id: \.self) { t in
                        chip(IT.vehicleType(t), symbol: VehicleGlyph.symbol(t), on: typeFilter == t) { typeFilter = t; classFilter = nil }
                    }
                }
                .padding(.horizontal)
            }
            if classes.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chip("Ogni classe", symbol: "line.3.horizontal.decrease", on: classFilter == nil) { classFilter = nil }
                        ForEach(classes, id: \.self) { c in chip(IT.vehicleClass(c), symbol: nil, on: classFilter == c) { classFilter = c } }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    private func chip(_ title: String, symbol: String?, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol { Image(systemName: symbol).font(.caption.weight(.bold)) }
                Text(title).font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 11).padding(.vertical, 7)
            .background(on ? AnyShapeStyle(VC.pink) : AnyShapeStyle(.ultraThinMaterial), in: Capsule())
            .foregroundStyle(on ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}
