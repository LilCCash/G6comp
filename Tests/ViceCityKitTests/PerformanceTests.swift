import Foundation
import Testing
@testable import ViceCityKit

/// Carico realistico: ~10.000 luoghi (come places.json di GTA6Help). Soglie larghe: servono a intercettare regressioni
/// algoritmiche (O(n²)), non a misurare il dispositivo.
@Suite struct PerformanceTests {
    private func places(_ n: Int, source: String) -> [MapPlace] {
        (0..<n).map { i in
            MapPlace(id: "\(source):\(i)", name: "Luogo \(i % 700)", categorySlug: "cat\(i % 97)", categoryName: "Cat \(i % 97)", group: "g",
                     coordinate: GameCoordinate(x: Double((i * 37) % 13600) - 10400, y: Double((i * 53) % 18600) - 8200),
                     area: nil, note: nil, trust: .community, provenance: [Provenance(sourceID: source, attribution: source)])
        }
    }

    @Test func dedupeTenThousandPlaces() {
        let all = places(10_000, source: "a") + places(2_000, source: "b")
        let t0 = Date()
        let merged = PlaceDeduper.merge(all)
        #expect(Date().timeIntervalSince(t0) < 5)
        #expect(merged.count <= all.count && merged.count >= 10_000)
    }

    @Test func searchOverLargeIndex() {
        let docs = (0..<15_000).map { SearchDocument(id: "place:\($0)", kind: .place, title: "Luogo \($0 % 900) quartiere \($0 % 40)", keywords: "cat\($0 % 97)") }
        let index = SearchIndex(documents: docs)
        let t0 = Date()
        for q in ["luogo 12", "quart", "luog 700", "zzzz"] { _ = index.grouped(q) }
        #expect(Date().timeIntervalSince(t0) < 3)
    }
}
