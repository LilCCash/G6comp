import Foundation

/// Utilità minime per leggere HTML pubblico lato dispositivo (nessuna dipendenza). Pensata per pagine generate
/// lato server con markup stabile; ogni parser che la usa deve contare gli elementi scartati, non fallire.
enum HTMLScan {
    static func decodeEntities(_ s: String) -> String {
        guard s.contains("&") else { return s }
        var out = s
        for (k, v) in [("&amp;", "&"), ("&#39;", "'"), ("&#x27;", "'"), ("&quot;", "\""), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " ")] {
            out = out.replacingOccurrences(of: k, with: v)
        }
        return out
    }

    /// Testo senza tag, entità decodificate e spazi compattati.
    static func text(_ html: String) -> String {
        let stripped = html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        return decodeEntities(stripped).split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    static func matches(_ pattern: String, in s: String, options: NSRegularExpression.Options = [.dotMatchesLineSeparators]) -> [[String]] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return [] }
        let ns = s as NSString
        return re.matches(in: s, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { i in
                let r = m.range(at: i)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
        }
    }

    static func first(_ pattern: String, in s: String) -> [String]? { matches(pattern, in: s).first }

    /// Attributi `data-*` di un tag di apertura.
    static func dataAttributes(_ tag: String) -> [String: String] {
        var out: [String: String] = [:]
        for m in matches(#"\sdata-([a-z0-9-]+)(?:="([^"]*)")?"#, in: tag) { out[m[1]] = decodeEntities(m[2]) }
        return out
    }

    static func price(_ s: String) -> Int? {
        Int(s.filter(\.isNumber))
    }

    static func titleCased(slug: String) -> String {
        slug.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
    }
}
