import Foundation

public enum GTATownStory {
    private static func ds(_ id: String, _ url: String, days: Double, html: Bool = true) -> DatasetDescriptor {
        DatasetDescriptor(id: id, sourceID: GTATown.sourceID, url: URL(string: url)!, minRefreshInterval: days * 86_400, accept: html ? "text/html" : "application/json")
    }

    public static let moneyDataset = ds("gtatown.page.money", "https://gtatown.com/money", days: 3)
    public static let missablesDataset = ds("gtatown.page.missables", "https://gtatown.com/track/missables", days: 3)
    public static let robberiesDataset = ds("gtatown.page.robberies", "https://gtatown.com/robberies", days: 3)
    public static let safeCodesDataset = ds("gtatown.page.safe-codes", "https://gtatown.com/robberies/safe-codes", days: 3)

    /// Guide dell'API ufficiale (nessuna chiave, "cite Source: GTA Town").
    public static let guideTopics: [(topic: String, title: String)] = [
        ("chapter-1", "Capitolo 1"), ("chapter-2", "Capitolo 2"), ("chapter-3", "Capitolo 3"), ("chapter-guide", "Guida ai capitoli"),
        ("robbery-tips", "Consigli per le rapine"), ("bank-vault-jobs", "Colpi in banca e caveau"), ("heists", "Colpi"),
        ("stash-bags", "Borse e bottino"), ("bank-account", "Conto in banca"), ("what-to-buy-first", "Cosa comprare per primo"),
        ("after-the-story", "Dopo la storia")
    ]

    public static func guideDataset(topic: String) -> DatasetDescriptor? {
        guard guideTopics.contains(where: { $0.topic == topic }) else { return nil }
        return ds("gtatown.api.guide.\(topic)", "https://gtatown.com/api/v1/guides/\(topic)", days: 7, html: false)
    }

    public static func locationDataset(slug: String) -> DatasetDescriptor? {
        guard let enc = slug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return ds("gtatown.api.location.\(slug)", "https://gtatown.com/api/v1/locations/\(enc)", days: 30, html: false)
    }

    // MARK: Guide

    private struct RawGuide: Decodable {
        var name: String; var url: String?; var answer: String?; var body: String?; var updated: String?
        var facts: [Fact]?; var faq: [FAQ]?
        struct Fact: Decodable { var k: String; var v: String }
        struct FAQ: Decodable { var q: String; var a: String }
    }

    public static func parseGuide(_ data: Data) throws -> GuideDoc {
        guard !data.isEmpty else { throw ParseError.emptyPayload }
        let g = try JSONDecoder().decode(RawGuide.self, from: data)
        return GuideDoc(name: g.name, url: g.url, answer: g.answer, facts: (g.facts ?? []).map { "\($0.k): \($0.v)" },
                        sections: sections(fromMarkdown: g.body ?? ""), faq: (g.faq ?? []).map { .init(q: $0.q, a: $0.a) }, updated: g.updated)
    }

    /// "## Titolo" + righe "- **inizio** testo" (o "- testo").
    static func sections(fromMarkdown body: String) -> [GuideSection] {
        var out: [GuideSection] = []
        for raw in body.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("## ") {
                out.append(GuideSection(title: String(line.dropFirst(3)), bullets: []))
            } else if line.hasPrefix("- "), !out.isEmpty {
                let t = String(line.dropFirst(2))
                if t.hasPrefix("**"), let end = t.range(of: "**", range: t.index(t.startIndex, offsetBy: 2)..<t.endIndex) {
                    let lead = String(t[t.index(t.startIndex, offsetBy: 2)..<end.lowerBound])
                    out[out.count - 1].bullets.append(GuideBullet(lead: lead, text: String(t[end.upperBound...]).trimmingCharacters(in: .whitespaces)))
                } else {
                    out[out.count - 1].bullets.append(GuideBullet(lead: nil, text: t))
                }
            }
        }
        return out.filter { !$0.bullets.isEmpty }
    }

    // MARK: Soldi

    public static func parseMoney(html: Data) throws -> ParseResult<MoneyMethod> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        let rows = HTMLScan.matches(#"<li id="([^"]+)" class="ce-row"[^>]*>.*?<span class="ce-pin num"[^>]*>(\d+)</span><span class="txt"[^>]*><b[^>]*>(.*?)</b><span class="t-meta"[^>]*>(.*?)</span></span><span class="money-r"[^>]*><span class="money-pay num"[^>]*>(.*?)</span><span class="t-meta"[^>]*>(.*?)</span>"#, in: page)
        guard !rows.isEmpty else { throw ParseError.missingList("ce-row") }
        let items = rows.map { r in
            MoneyMethod(id: r[1], rank: Int(r[2]) ?? 0, name: HTMLScan.text(r[3]), detail: HTMLScan.text(r[4]), pay: HTMLScan.text(r[5]), chapter: HTMLScan.text(r[6]))
        }
        return ParseResult(items: items, skipped: 0, upstreamUpdated: nil)
    }

    // MARK: Missables

    public static func parseMissables(html: Data) throws -> ParseResult<Missable> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        var items: [Missable] = []
        var skipped = 0
        for sec in page.components(separatedBy: "<h2 id=\"mx").dropFirst() {
            guard let h = HTMLScan.first(#"^\d+"[^>]*>(.*?)<span class="chip"#, in: sec) else { continue }
            let title = HTMLScan.text(h[1])
            let number = Int(title.drop(while: { !$0.isNumber }).prefix(while: { $0.isNumber })) ?? 0
            let body = sec.components(separatedBy: "<h2").first ?? sec
            for chunk in body.components(separatedBy: "data-track=\"missables/").dropFirst() {
                let row = ["", "data-track=\"missables/" + chunk]
                guard let slug = HTMLScan.first(#"^data-track="missables/([^"]+)""#, in: row[1])?[1] else { skipped += 1; continue }
                let name = HTMLScan.first(#"<span class="redact"[^>]*>(.*?)</span>"#, in: row[1]).map { HTMLScan.text($0[1]) } ?? ""
                if name.isEmpty || row[1].contains("data-sx=") {
                    items.append(Missable(id: slug, chapterTitle: title, chapter: number, title: "", detail: "", mission: nil, hidden: true))
                    continue
                }
                items.append(Missable(
                    id: slug, chapterTitle: title, chapter: number, title: name,
                    detail: HTMLScan.first(#"spoil-val"[^>]*>(.*?)</span>"#, in: row[1]).map { HTMLScan.text($0[1]) } ?? "",
                    mission: HTMLScan.first(#"<a class="val pk-mx-m"[^>]*><span class="redact"[^>]*>(.*?)</span>"#, in: row[1]).map { HTMLScan.text($0[1]) }))
            }
        }
        guard !items.isEmpty else { throw ParseError.missingList("missables") }
        return ParseResult(items: items, skipped: skipped, upstreamUpdated: nil)
    }

    // MARK: Rapine

    public static func parseRobberies(html: Data) throws -> RobberyIndex {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)

        // Elenco "da spuntare" per contea: banche, smash 'n' grab, prestiti.
        var spots: [RobberySpot] = []
        var seen = Set<String>()
        let parts = page.components(separatedBy: "Robberies in ")
        for part in parts.dropFirst() {
            guard let county = HTMLScan.first(#"^([A-Za-z -]+?)\s*<"#, in: part)?[1] else { continue }
            let block = part.components(separatedBy: "<h2").first ?? part
            for m in HTMLScan.matches(#"<a class="lbl" href="/locations/([^"]+)" title="([^"]*)""#, in: block) where seen.insert(m[1]).inserted {
                spots.append(RobberySpot(slug: m[1], name: HTMLScan.decodeEntities(m[2]), county: county.trimmingCharacters(in: .whitespaces)))
            }
        }

        // Gruppi con righe `rb-row` (banche con bottino, fence, operazioni illegali…).
        var groups: [RobberyGroup] = []
        let headingPattern = #"<h2[^>]*class="[^"]*(?:rb-h|fold-h)[^"]*"[^>]*>(.*?)<span class="[^"]*(?:t-meta|fold-n)[^"]*"#
        let chunks = page.components(separatedBy: "<h2")
        for chunk in chunks.dropFirst() {
            guard let h = HTMLScan.first(headingPattern, in: "<h2" + chunk) else { continue }
            let title = HTMLScan.text(h[1])
            var rows: [RobberyRow] = []
            for (i, r) in HTMLScan.matches(#"<li class="rb-row"[^>]*>(.*?)</li>"#, in: chunk).enumerated() {
                guard let name = HTMLScan.first(#"<b[^>]*>(.*?)</b>"#, in: r[1]).map({ HTMLScan.text($0[1]) }), !name.isEmpty, !name.hasPrefix("Hidden") else { continue }
                rows.append(RobberyRow(
                    id: "\(title)|\(i)|\(name)", name: name,
                    details: HTMLScan.first(#"</b><span class="t-meta"[^>]*>(.*?)</span>"#, in: r[1]).map { HTMLScan.text($0[1]) } ?? "",
                    take: HTMLScan.first(#"<span class="rb-val[^"]*"[^>]*>(.*?)</span>"#, in: r[1]).map { HTMLScan.text($0[1]) },
                    chips: HTMLScan.matches(#"<span class="chip"[^>]*>(.*?)</span>"#, in: r[1]).map { HTMLScan.text($0[1]) },
                    mapSlug: HTMLScan.first(#"href="/map\?m=([^"]+)""#, in: r[1])?[1]))
            }
            rows.removeAll { $0.name == "How they work" }
            if !rows.isEmpty, !title.hasPrefix("Safe codes") { groups.append(RobberyGroup(title: title, rows: rows)) }
        }
        guard !spots.isEmpty || !groups.isEmpty else { throw ParseError.missingList("robberies") }
        return RobberyIndex(spots: spots, groups: groups)
    }

    // MARK: Casseforti

    public static func parseSafeCodes(html: Data) throws -> ParseResult<SafeCode> {
        guard !html.isEmpty else { throw ParseError.emptyPayload }
        let page = String(decoding: html, as: UTF8.self)
        var items: [SafeCode] = []
        var skipped = 0
        for group in page.components(separatedBy: #"<p class="t-sub lk-county""#).dropFirst() {
            let county = HTMLScan.first(#"[^>]*>([^<]*?)\s*<span"#, in: group).map { HTMLScan.text($0[1]) } ?? ""
            for row in HTMLScan.matches(#"<li class="lk-row" id="safe-([^"]*)"[^>]*>(.*?)</li>"#, in: group) {
                let r = row[2]
                let detail = HTMLScan.first(#"href="/robberies/safe-codes/([^"]+)""#, in: r)?[1]
                guard let name = HTMLScan.first(#"<h2 class="lk-name"[^>]*>(.*?)</h2>"#, in: r).map({ HTMLScan.text($0[1]) }),
                      let slug = detail ?? Optional(row[1]), !slug.isEmpty,
                      let code = HTMLScan.first(#"<b class="lk-code[^"]*"[^>]*>(.*?)</b>"#, in: r).map({ HTMLScan.text($0[1]) }), !code.isEmpty else { skipped += 1; continue }
                let areaRaw = HTMLScan.first(#"</h2><span class="t-meta"[^>]*>(.*?)</span>"#, in: r).map { HTMLScan.text($0[1]) } ?? ""
                items.append(SafeCode(
                    id: slug, county: county, name: name.replacingOccurrences(of: " safe code", with: ""),
                    area: areaRaw.replacingOccurrences(of: " · Unconfirmed", with: ""),
                    clue: HTMLScan.first(#"<span class="lk-clue"[^>]*>(.*?)</span>"#, in: r).map { HTMLScan.text($0[1]) } ?? "",
                    code: code, unconfirmed: areaRaw.contains("Unconfirmed"),
                    locationSlug: HTMLScan.first(#"href="/map\?m=([^"]+)""#, in: r)?[1], hasDetailPage: detail != nil))
            }
        }
        guard !items.isEmpty else { throw ParseError.missingList("lk-row") }
        return ParseResult(items: items, skipped: skipped, upstreamUpdated: nil)
    }

    // MARK: Posizione

    private struct RawLocation: Decodable {
        var name: String; var area: String?; var county: String?; var description: String?; var steps: [String]?; var x: Double?; var y: Double?
    }

    public static func parseLocation(_ data: Data) throws -> TownLocation {
        let l = try JSONDecoder().decode(RawLocation.self, from: data)
        guard let x = l.x, let y = l.y else { throw ParseError.missingList("x,y") }
        return TownLocation(name: l.name, area: l.area, county: l.county, description: l.description, steps: l.steps ?? [],
                            coordinate: GameCoordinate(gtaTownMapX: x, mapY: y))
    }
}
