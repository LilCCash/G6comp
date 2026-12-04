import Foundation

// MARK: GTA6Help — catalogo abbigliamento (dati serializzati nella pagina /clothing/)

public enum GTA6HelpClothing {
    public static let indexURL = URL(string: "https://gta6help.com/clothing/")!

    private struct Named: Decodable { var slug: String; var name: String }
    private struct Card: Decodable {
        var slug: String, name: String, type: String
        var brand: Int?, who: [String]?, how: String?, stores: [Int]?, hexes: [String]?, prices: [Int]?, min: Int?, max: Int?
        var photo: Photo?
        struct Photo: Decodable { var slug: String?; var color: String?; var by: String? }
    }
    private struct Catalog: Decodable {
        var cards: LossyList<Card>
        var brands: [Named]
        var stores: [Named]
    }

    /// Estrae il catalogo dalla pagina. Gli elementi non decodificabili vengono contati.
    public static func parse(html: Data) throws -> ParseResult<ClothingItem> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        let payload = nextPayload(page)
        guard let range = payload.range(of: "\"catalog\":{\"cards\":[") else { throw ParseError.missingList("catalog") }
        let objStart = payload.index(range.lowerBound, offsetBy: "\"catalog\":".count)
        guard let json = balancedObject(in: payload, from: objStart) else { throw ParseError.missingList("catalog") }
        let cat = try JSONDecoder().decode(Catalog.self, from: Data(json.utf8))
        let items = cat.cards.items.map { c in
            ClothingItem(
                id: c.slug, name: c.name, type: c.type,
                brand: c.brand.flatMap { $0 >= 0 && $0 < cat.brands.count ? cat.brands[$0].name : nil },
                who: c.who ?? [], how: c.how ?? "store",
                stores: (c.stores ?? []).compactMap { $0 >= 0 && $0 < cat.stores.count ? cat.stores[$0].name : nil },
                hexes: c.hexes ?? [], prices: c.prices ?? [], minPrice: c.min, maxPrice: c.max,
                photoSlug: c.photo?.slug, photoColor: c.photo?.color, photoBy: c.photo?.by)
        }
        return ParseResult(items: items, skipped: cat.cards.skipped, upstreamUpdated: nil)
    }

    /// Concatena i frammenti `self.__next_f.push([1,"…"])` decodificandoli come stringhe JSON.
    static func nextPayload(_ page: String) -> String {
        var out = ""
        var cursor = page.startIndex
        let open = "self.__next_f.push([1,\""
        while let o = page.range(of: open, range: cursor..<page.endIndex) {
            guard let c = page.range(of: "\"])</script>", range: o.upperBound..<page.endIndex) else { break }
            let raw = String(page[o.upperBound..<c.lowerBound])
            if let s = try? JSONDecoder().decode(String.self, from: Data(("\"" + raw + "\"").utf8)) { out += s }
            cursor = c.upperBound
        }
        return out
    }

    /// Oggetto JSON bilanciato che inizia in `from` (rispetta le stringhe).
    static func balancedObject(in s: String, from: String.Index) -> String? {
        var depth = 0, inString = false, escaped = false
        var i = from
        while i < s.endIndex {
            let ch = s[i]
            if inString {
                if escaped { escaped = false } else if ch == "\\" { escaped = true } else if ch == "\"" { inString = false }
            } else if ch == "\"" { inString = true }
            else if ch == "{" { depth += 1 }
            else if ch == "}" {
                depth -= 1
                if depth == 0 { return String(s[from...i]) }
            }
            i = s.index(after: i)
        }
        return nil
    }
}

// MARK: GTA Town — Hair & beauty (liste con attributi data-*)

public enum GTATownBeauty {
    public static let hairURL = URL(string: "https://gtatown.com/appearance/hairstyles")!
    public static let tattooURL = URL(string: "https://gtatown.com/appearance/tattoos")!

    public static func parse(html: Data) throws -> ParseResult<BeautyItem> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        let rows = HTMLScan.matches(#"<li (data-kind="[a-z-]+"[^>]*)>(.*?)</li>"#, in: page)
        guard !rows.isEmpty else { throw ParseError.missingList("li[data-kind]") }
        var skipped = 0
        var seen = Set<String>()
        var items: [BeautyItem] = []
        for r in rows {
            let attrs = HTMLScan.dataAttributes(" " + r[1])
            guard let kind = attrs["kind"].flatMap(BeautyKind.init(rawValue:)),
                  let name = HTMLScan.first(#"<span class="sty-rn">(.*?)</span>"#, in: r[2]).map({ HTMLScan.text($0[1]) }), !name.isEmpty else { skipped += 1; continue }
            let who = (attrs["who"] ?? "").split(separator: " ").map(String.init)
            let zone = attrs["zone"].flatMap { $0.isEmpty ? nil : $0 }
            let atSlugs = (attrs["at"] ?? "").split(separator: " ").map(String.init)
            var places = atSlugs.map(HTMLScan.titleCased(slug:))
            if kind == .tattoo, let n = HTMLScan.first(#"<a class="t-meta u" href="/style/parlors/[^"]*">(.*?)</a>"#, in: r[2]) { places = [HTMLScan.text(n[1])] }
            let dye = HTMLScan.first(#"(\d+) colours from \$(\d+)"#, in: r[2])
            let hexes = HTMLScan.matches(#"--sw:(#[0-9a-fA-F]{3,8})"#, in: r[2]).map { $0[1] }
            let id = [kind.rawValue, TextNormalizer.key(name), zone ?? "", who.joined(separator: "+"), atSlugs.joined(separator: "+")].joined(separator: "|")
            guard seen.insert(id).inserted else { skipped += 1; continue }
            items.append(BeautyItem(
                id: id, kind: kind, name: name, zone: zone, who: who,
                price: attrs["p"].flatMap(Int.init) ?? HTMLScan.first(#"<span class="sty-price num">(.*?)</span>"#, in: r[2]).flatMap { HTMLScan.price($0[1]) },
                places: places, colourCount: dye.flatMap { Int($0[1]) }, hexes: Array(hexes.prefix(12))))
        }
        return ParseResult(items: items, skipped: skipped, upstreamUpdated: nil)
    }
}
