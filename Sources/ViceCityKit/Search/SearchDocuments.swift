import Foundation

/// Costruisce i documenti di ricerca dai modelli interni. L'id è "<tipo>:<id modello>".
public enum SearchDocuments {
    public static func vehicle(_ v: Vehicle) -> SearchDocument {
        SearchDocument(id: "vehicle:" + v.id, kind: .vehicle, title: v.name,
                       subtitle: [v.manufacturer, v.class].compactMap { $0 }.joined(separator: " · "),
                       keywords: [v.type, v.realLife].compactMap { $0 }.joined(separator: " "))
    }

    public static func weapon(_ w: Weapon) -> SearchDocument {
        SearchDocument(id: "weapon:" + w.id, kind: .weapon, title: w.name,
                       subtitle: [w.manufacturer, w.class].compactMap { $0 }.joined(separator: " · "),
                       keywords: [w.realLife, w.attachments].compactMap { $0 }.joined(separator: " "))
    }

    public static func mission(_ m: Mission) -> SearchDocument {
        SearchDocument(id: "mission:" + m.id, kind: .mission, title: m.name, subtitle: m.chapter,
                       keywords: m.protagonist ?? "")
    }

    public static func cheat(_ c: Cheat) -> SearchDocument {
        SearchDocument(id: "cheat:" + c.id, kind: .cheat, title: c.name, subtitle: c.category, keywords: c.effect ?? "")
    }

    public static func trophy(_ t: Trophy) -> SearchDocument {
        SearchDocument(id: "trophy:" + t.id, kind: .trophy, title: t.name, subtitle: t.grade, keywords: t.description ?? "")
    }

    public static func challenge(_ c: Challenge) -> SearchDocument {
        SearchDocument(id: "challenge:" + c.id, kind: .challenge, title: c.name, subtitle: c.category, keywords: c.requirement ?? "")
    }

    public static func place(_ p: MapPlace) -> SearchDocument {
        SearchDocument(id: "place:" + p.id, kind: .place, title: p.name,
                       subtitle: [p.categoryName, p.area].compactMap { $0 }.joined(separator: " · "),
                       keywords: p.group)
    }

    /// Voce vice-city.app. L'id è "entry:<collezione>/<slug>".
    public static func entry(_ e: VCEntry, collection: ViceCityCollection) -> SearchDocument {
        SearchDocument(id: "entry:\(collection.rawValue)/\(e.slug)", kind: .entry, title: e.name,
                       subtitle: collection.title,
                       keywords: [e.summary, e.text("category"), e.text("kind"), e.text("place"), e.text("character"), e.text("store")].compactMap { $0 }.joined(separator: " "))
    }
}
