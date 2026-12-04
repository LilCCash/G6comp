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

    public static func clothing(_ c: ClothingItem) -> SearchDocument {
        let who = c.who.map { $0.capitalized }.joined(separator: " e ")
        return SearchDocument(id: "clothing:" + c.id, kind: .clothing, title: c.name,
                              subtitle: [c.typeTitle, c.brand, who].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "),
                              keywords: ([c.type, c.brand ?? ""] + c.stores).joined(separator: " "))
    }

    public static func beauty(_ b: BeautyItem) -> SearchDocument {
        let who = b.who.map { $0.capitalized }.joined(separator: " e ")
        return SearchDocument(id: "beauty:" + b.id, kind: .beauty, title: b.name,
                              subtitle: [b.kind.title, b.zoneTitle, who].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "),
                              keywords: ([b.kind.rawValue, b.zone ?? ""] + b.places).joined(separator: " "))
    }

    public static func article(_ a: HubArticle) -> SearchDocument {
        SearchDocument(id: "article:" + a.id, kind: .article, title: a.title,
                       subtitle: [a.section.capitalized, a.statusTitle].joined(separator: " · "), keywords: a.summary ?? "")
    }

    public static func money(_ m: MoneyMethod) -> SearchDocument {
        SearchDocument(id: "money:" + m.id, kind: .money, title: m.name, subtitle: [m.pay, m.chapter].joined(separator: " · "), keywords: m.detail)
    }

    /// Il codice NON entra nell'indice: resta coperto finché l'utente non lo mostra.
    public static func safe(_ s: SafeCode) -> SearchDocument {
        SearchDocument(id: "safe:" + s.id, kind: .safe, title: s.name, subtitle: ["Cassaforte", s.area].filter { !$0.isEmpty }.joined(separator: " · "), keywords: s.county)
    }
}
