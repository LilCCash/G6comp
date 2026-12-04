import Foundation

public enum SearchKind: String, CaseIterable, Codable, Sendable {
    case vehicle, weapon, mission, cheat, trophy, challenge, place, entry, clothing, beauty, article, money, safe
}

public struct SearchDocument: Identifiable, Hashable, Sendable {
    public var id: String          // univoco tra i tipi, es. "vehicle:bravado-buffalo-07"
    public var kind: SearchKind
    public var title: String
    public var subtitle: String?
    public var keywords: String

    public init(id: String, kind: SearchKind, title: String, subtitle: String? = nil, keywords: String = "") {
        self.id = id; self.kind = kind; self.title = title; self.subtitle = subtitle; self.keywords = keywords
    }
}

public struct SearchHit: Hashable, Sendable {
    public var document: SearchDocument
    public var score: Int
}

/// Sinonimi italiano -> inglese (i dati delle fonti sono in inglese) e varianti comuni.
public enum Synonyms {
    public static let phrases: [String: String] = ["cassa forte": "cassaforte", "hair salon": "parrucchiere", "auto rare": "autorare"]

    public static let map: [String: [String]] = [
        "cerchi": ["wheels", "rims"], "cerchio": ["wheels", "rims"], "ruote": ["wheels"],
        "parrucchiere": ["hair", "salon", "hairdresser"], "barbiere": ["barber"],
        "tatuaggi": ["tattoo", "tattoos"], "tatuatore": ["tattoo"], "tatuaggio": ["tattoo"],
        "officina": ["garage", "customs", "workshop", "mod"], "officine": ["garage", "customs", "workshop"],
        "cassaforte": ["safe", "safes"], "casseforti": ["safe", "safes"],
        "auto": ["car", "vehicle"], "automobile": ["car", "vehicle"], "automobili": ["car", "vehicle"],
        "moto": ["bike", "motorcycle"], "barche": ["boat"], "barca": ["boat"],
        "elicottero": ["helicopter"], "aereo": ["plane", "aircraft"],
        "armi": ["weapon", "gun"], "arma": ["weapon", "gun"], "pistola": ["pistol"], "fucile": ["rifle"],
        "missione": ["mission"], "missioni": ["mission"],
        "negozio": ["store", "shop"], "negozi": ["store", "shop"],
        "vestiti": ["clothes", "clothing"], "abiti": ["clothes", "clothing"], "scarpe": ["shoe", "shoes"],
        "banca": ["bank"], "rapina": ["robbery", "heist"], "rapine": ["robbery", "heist"],
        "segreti": ["secret", "easter"], "segreto": ["secret", "easter"], "misteri": ["mystery"],
        "trucchi": ["cheat", "cheats"], "trofei": ["trophy", "trophies"], "sfide": ["challenge"],
        "collezionabili": ["collectible", "collectibles"], "pacchetti": ["package"],
        "autorare": ["rare", "standout"], "dirigibile": ["blimp"]
    ]
}

public struct SearchIndex: Sendable {
    private struct Entry: Sendable {
        var doc: SearchDocument
        var titleNorm: String
        var titleTokens: [String]
        var tokens: [String]
    }

    private let entries: [Entry]

    public init(documents: [SearchDocument]) {
        entries = documents.map { d in
            let tt = TextNormalizer.tokens(d.title)
            let all = tt + TextNormalizer.tokens(d.subtitle ?? "") + TextNormalizer.tokens(d.keywords)
            return Entry(doc: d, titleNorm: TextNormalizer.normalize(d.title), titleTokens: tt, tokens: all)
        }
    }

    public var count: Int { entries.count }

    public func search(_ query: String, kinds: Set<SearchKind>? = nil, limit: Int = 60) -> [SearchHit] {
        let qNorm = Self.applyPhrases(TextNormalizer.normalize(query))
        let qTokens = qNorm.split(separator: " ").map(String.init)
        guard !qTokens.isEmpty else { return [] }
        let alternatives = qTokens.map { [$0] + (Synonyms.map[$0] ?? []) }

        var hits = run(qNorm, alternatives, kinds, fuzzy: false)
        if hits.isEmpty { hits = run(qNorm, alternatives, kinds, fuzzy: true) }
        hits.sort { ($0.score, $1.document.title) > ($1.score, $0.document.title) }
        return Array(hits.prefix(limit))
    }

    /// Risultati raggruppati per tipo, nell'ordine di `SearchKind.allCases`.
    public func grouped(_ query: String, kinds: Set<SearchKind>? = nil, perGroup: Int = 10) -> [(kind: SearchKind, hits: [SearchHit])] {
        let all = search(query, kinds: kinds, limit: 400)
        return SearchKind.allCases.compactMap { k in
            let h = all.filter { $0.document.kind == k }
            return h.isEmpty ? nil : (k, Array(h.prefix(perGroup)))
        }
    }

    private static func applyPhrases(_ q: String) -> String {
        var s = q
        for (phrase, repl) in Synonyms.phrases where s.contains(phrase) { s = s.replacingOccurrences(of: phrase, with: repl) }
        return s
    }

    private func run(_ qNorm: String, _ alts: [[String]], _ kinds: Set<SearchKind>?, fuzzy: Bool) -> [SearchHit] {
        var out: [SearchHit] = []
        for e in entries {
            if let kinds, !kinds.contains(e.doc.kind) { continue }
            var total = 0
            var ok = true
            for options in alts {
                var best = 0
                for (i, a) in options.enumerated() {
                    // il termine digitato conta più di un suo sinonimo
                    best = max(best, Self.score(a, e, fuzzy: fuzzy) - (i == 0 ? 0 : 1))
                }
                if best <= 0 { ok = false; break }
                total += best
            }
            guard ok else { continue }
            if e.titleNorm == qNorm { total += 10 } else if e.titleNorm.hasPrefix(qNorm) { total += 5 }
            out.append(SearchHit(document: e.doc, score: total))
        }
        return out
    }

    private static func score(_ q: String, _ e: Entry, fuzzy: Bool) -> Int {
        var best = 0
        for t in e.tokens {
            let inTitle = e.titleTokens.contains(t)
            let bonus = inTitle ? 2 : 0
            if t == q { best = max(best, 4 + bonus) }
            else if t.hasPrefix(q) { best = max(best, 3 + bonus) }
            else if q.count >= 3, t.contains(q) { best = max(best, 2 + bonus) }
            else if fuzzy, q.count >= 4 {
                let limit = q.count >= 8 ? 2 : 1
                if TextNormalizer.editDistance(q, t, limit: limit) != nil { best = max(best, 1 + bonus) }
            }
        }
        return best
    }
}
