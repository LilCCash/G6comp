import Foundation

public struct VehiclePart: Hashable, Codable, Sendable { public var name: String; public var price: Int }

public struct VehiclePartGroup: Identifiable, Hashable, Codable, Sendable {
    public var id: String
    public var title: String
    public var parts: [VehiclePart]
}

public struct ModShopRef: Hashable, Codable, Sendable {
    public var name: String
    public var area: String?
}

/// Catalogo parti di un veicolo, come pubblicato nella scheda di GTA Town ("Parts and prices", "Where to mod it").
public struct VehicleCatalog: Hashable, Codable, Sendable {
    public var shops: [ModShopRef]
    public var note: String?          // es. "Pegassi Vitello: a Luxury car. Its specialist shop unlocks its exclusive parts."
    public var summary: String?       // es. "86 parts, $300 to $6,000."
    public var groups: [VehiclePartGroup]
    public var partCount: Int { groups.reduce(0) { $0 + $1.parts.count } }
}

public struct BuildSummary: Identifiable, Hashable, Codable, Sendable {
    public var id: String             // seed-… / id GTA Town
    public var vehicleSlug: String
    public var title: String
    public var builder: String?
    public var cost: String?          // "$200+"
    public var partsLabel: String?    // "2 parts" / "Stock"
    public var colour: String?
    public var shopSlug: String?
    public var url: URL? { URL(string: "https://gtatown.com/garage/builds/\(id)") }
}

public struct BuildDetail: Hashable, Codable, Sendable {
    public var title: String
    public var credit: String?        // "Build by X on YouTube"
    public var paint: [String]
    public var wheels: String?
    public var parts: [BuildPart]
    public struct BuildPart: Hashable, Codable, Sendable { public var name: String; public var priceLabel: String? }
}

public enum GTATownGarage {
    public static func vehiclePageDataset(slug: String) -> DatasetDescriptor? {
        guard let enc = slug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://gtatown.com/garage/vehicles/\(enc)") else { return nil }
        return DatasetDescriptor(id: "gtatown.page.vehicle.\(slug)", sourceID: GTATown.sourceID, url: url, minRefreshInterval: 7 * 86_400, accept: "text/html")
    }

    public static let buildsIndex = DatasetDescriptor(
        id: "gtatown.page.builds", sourceID: GTATown.sourceID, url: URL(string: "https://gtatown.com/garage/builds")!,
        minRefreshInterval: 3 * 86_400, accept: "text/html")

    public static func buildDataset(id: String) -> DatasetDescriptor? {
        guard let enc = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://gtatown.com/garage/builds/\(enc)") else { return nil }
        return DatasetDescriptor(id: "gtatown.page.build.\(id)", sourceID: GTATown.sourceID, url: url, minRefreshInterval: 14 * 86_400, accept: "text/html")
    }

    public static func parseCatalog(html: Data) throws -> VehicleCatalog {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)

        var shops: [ModShopRef] = []
        var note: String?
        if let r = page.range(of: "id=\"mods\""), let end = page.range(of: "id=\"parts\"", range: r.upperBound..<page.endIndex) ?? page.range(of: "</section>", range: r.upperBound..<page.endIndex) {
            let block = String(page[r.upperBound..<end.lowerBound])
            note = HTMLScan.first(#"<p class="t-meta"[^>]*>(.*?)</p>"#, in: block).map { HTMLScan.text($0[1]) }
            shops = HTMLScan.matches(#"<b[^>]*>(.*?)</b><span class="t-meta"[^>]*>(.*?)</span>"#, in: block)
                .map { ModShopRef(name: HTMLScan.text($0[1]), area: HTMLScan.text($0[2])) }
        }

        var summary: String?
        var groups: [VehiclePartGroup] = []
        if let r = page.range(of: "id=\"parts\"") {
            let tail = String(page[r.upperBound...])
            summary = HTMLScan.first(#"^[^>]*>.*?</h2><p class="t-meta"[^>]*>(.*?)</p>"#, in: String(tail.prefix(600))).map { HTMLScan.text($0[1]) }
            for d in HTMLScan.matches(#"<details class="fold" id="parts-([a-z0-9-]+)"[^>]*>(.*?)</details>"#, in: tail) {
                let title = HTMLScan.first(#"<h3 class="fold-h[^"]*">(.*?)<span"#, in: d[2]).map { HTMLScan.text($0[1]) } ?? HTMLScan.titleCased(slug: d[1])
                let parts = HTMLScan.matches(#"<span class="lbl">(.*?)</span><span class="val num">(.*?)</span>"#, in: d[2]).compactMap { m -> VehiclePart? in
                    guard let p = HTMLScan.price(m[2]) else { return nil }
                    return VehiclePart(name: HTMLScan.text(m[1]), price: p)
                }
                if !parts.isEmpty { groups.append(VehiclePartGroup(id: d[1], title: title, parts: parts)) }
            }
        }
        guard !groups.isEmpty || !shops.isEmpty else { throw ParseError.missingList("parts") }
        return VehicleCatalog(shops: shops, note: note, summary: summary, groups: groups)
    }

    public static func parseBuilds(html: Data) throws -> ParseResult<BuildSummary> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        let cards = HTMLScan.matches(#"<li class="bld-card"([^>]*)>(.*?)</article>"#, in: page)
        guard !cards.isEmpty else { throw ParseError.missingList("bld-card") }
        var skipped = 0
        let items: [BuildSummary] = cards.compactMap { c in
            let a = HTMLScan.dataAttributes(" " + c[1])
            guard let id = a["bid"], let car = a["car"],
                  let title = HTMLScan.first(#"<a class="sty-name"[^>]*>(.*?)</a>"#, in: c[2]).map({ HTMLScan.text($0[1]) }) else { skipped += 1; return nil }
            return BuildSummary(
                id: id, vehicleSlug: car, title: title,
                builder: HTMLScan.first(#"data-person>(.*?)</a>"#, in: c[2]).map { HTMLScan.text($0[1]) },
                cost: HTMLScan.first(#"<span class="sty-cost num">(.*?)</span>"#, in: c[2]).map { HTMLScan.text($0[1]) },
                partsLabel: HTMLScan.first(#"<span class="bld-pts">(.*?)</span>"#, in: c[2]).map { HTMLScan.text($0[1]) },
                colour: a["colour"].flatMap { $0.isEmpty ? nil : $0 }, shopSlug: a["shop"].flatMap { $0.isEmpty ? nil : $0 })
        }
        return ParseResult(items: items, skipped: skipped, upstreamUpdated: nil)
    }

    public static func parseBuildDetail(html: Data) throws -> BuildDetail {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        guard let title = HTMLScan.first(#"<h1[^>]*>(.*?)</h1>"#, in: page).map({ HTMLScan.text($0[1]) }) else { throw ParseError.missingList("h1") }
        let credit = HTMLScan.first(#""creditText":"(Build by [^"]+)""#, in: page).map { HTMLScan.decodeEntities($0[1]) }
        let paint = HTMLScan.matches(#"<span class="bld-chip"><i[^>]*></i>(.*?)</span>"#, in: page).map { HTMLScan.text($0[1]) }
        let wheels = HTMLScan.first(#"<span>Wheels</span></dt><dd><span class="bld-pv"><span>(.*?)</span>"#, in: page).map { HTMLScan.text($0[1]) }
        var parts: [BuildDetail.BuildPart] = []
        if let ul = HTMLScan.first(#"<ul class="bld-parts">(.*?)</ul>"#, in: page) {
            parts = HTMLScan.matches(#"<li><span>(.*?)</span>(?:<span class="num">(.*?)</span>)?</li>"#, in: ul[1])
                .map { BuildDetail.BuildPart(name: HTMLScan.text($0[1]), priceLabel: $0[2].isEmpty ? nil : HTMLScan.text($0[2])) }
        }
        return BuildDetail(title: title, credit: credit, paint: paint, wheels: wheels, parts: parts)
    }
}
