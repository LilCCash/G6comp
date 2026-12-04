import Foundation

/// Da dove proviene un'informazione. Conservata sempre, anche dopo il merge.
public struct Provenance: Hashable, Codable, Sendable {
    public var sourceID: String
    public var url: String?
    public var attribution: String

    public init(sourceID: String, url: String? = nil, attribution: String) {
        self.sourceID = sourceID
        self.url = url
        self.attribution = attribution
    }
}

/// Affidabilità di un dato: un valore con trust inferiore non sovrascrive uno superiore.
public enum Trust: Int, Codable, Comparable, Sendable {
    case unverified = 0
    case community = 1
    case verified = 2

    public static func < (a: Trust, b: Trust) -> Bool { a.rawValue < b.rawValue }
}
