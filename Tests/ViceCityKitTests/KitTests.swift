import Foundation
import Testing
@testable import ViceCityKit

func fixture(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
}

@Suite struct ParsingTests {
    @Test func vehicles() throws {
        let r = try GTATownParser.parse(Vehicle.self, from: fixture("vehicles"))
        #expect(r.items.count == 6)
        #expect(r.skipped == 0)
        let buffalo = try #require(r.items.first { $0.slug == "bravado-buffalo-07" })
        #expect(buffalo.manufacturer == "Bravado")
        #expect(buffalo.drivetrain == "RWD")
        #expect(buffalo.price == nil)
        #expect(buffalo.provenance.attribution == "Source: gtatown.com")
        #expect(buffalo.provenance.url == buffalo.url)
    }

    @Test func otherCatalogs() throws {
        #expect(try GTATownParser.parse(Weapon.self, from: fixture("weapons")).items.count == 4)
        #expect(try GTATownParser.parse(Mission.self, from: fixture("missions")).items.count == 4)
        let cheats = try GTATownParser.parse(Cheat.self, from: fixture("cheats")).items
        #expect(cheats.count == 3)
        #expect(try GTATownParser.parse(Trophy.self, from: fixture("trophies")).items.count == 3)
        #expect(try GTATownParser.parse(Challenge.self, from: fixture("challenges")).items.count == 3)
    }

    @Test func emptyPayloadThrows() {
        #expect(throws: ParseError.emptyPayload) { try GTATownParser.parse(Vehicle.self, from: Data()) }
    }

    @Test func lossyListSkipsBrokenEntries() throws {
        let json = #"{"updated":"x","entries":[{"slug":"a"},{"slug":"b","name":"B","type":"car","spoiler":false,"url":"u"}]}"#
        let r = try GTATownParser.parse(Vehicle.self, from: Data(json.utf8))
        #expect(r.items.map(\.slug) == ["b"])
        #expect(r.skipped == 1)
    }

    @Test func gta6HelpPlacesAndCategories() throws {
        let r = try GTA6HelpParser.parsePlaces(from: fixture("places"))
        #expect(r.skipped == 1)                      // elemento "broken"
        #expect(r.items.count == 12)
        let p = try #require(r.items.first { $0.id.hasPrefix("gta6help:gtadb:") })
        #expect(p.trust == .community)
        #expect(p.provenance.first?.attribution.contains("CC BY 4.0") == true)
        #expect(r.upstreamUpdated != nil)
        let c = try GTA6HelpParser.parseCategories(from: fixture("categories"))
        #expect(c.items.count == 5)
    }
}

@Suite struct CoordinateTests {
    @Test func gtaTownPixelsToMetres() {
        let c = GameCoordinate(gtaTownMapX: 32768, mapY: 32768)   // centro mondo
        #expect(c.x == 0 && c.y == 0)
        let corner = GameCoordinate(gtaTownMapX: 0, mapY: 0)      // alto-sinistra
        #expect(corner.x == -16384 && corner.y == 16384)
    }

    /// Verifica la trasformazione su coppie reali (stesso edificio in GTA Town e in gtadb via GTA6Help).
    @Test func transformMatchesGtadbWithinRounding() throws {
        let town = try GTATownParser.parseMapPlaces(from: fixture("locations"), group: "GTA Town")
        let help = try GTA6HelpParser.parsePlaces(from: fixture("places")).items
        #expect(town.skipped == 1)                    // riga senza coordinate
        var matched = 0
        for t in town.items {
            guard let h = help.first(where: { $0.normalizedName == t.normalizedName && $0.provenance.first?.sourceID == "gtadb" }) else { continue }
            #expect(t.coordinate.distance(to: h.coordinate) <= 2.0, "\(t.name)")
            matched += 1
        }
        #expect(matched == 8)
    }

    @Test func normalizedAndTileMath() {
        let c = GameCoordinate(x: 0, y: 0)
        #expect(c.normalized.u == 0.5 && c.normalized.v == 0.5)
        #expect(GameCoordinate.metresPerPixel(zoom: 5) == 1)
        let px = GameCoordinate(x: -16384, y: 16384).tilePixel(zoom: 5)
        #expect(px.px == 0 && px.py == 0)
        let back = GameCoordinate(normalizedU: 0.25, v: 0.75)
        #expect(back.x == -8192 && back.y == -8192)
    }
}

@Suite struct DedupTests {
    private func place(_ id: String, _ name: String, x: Double, y: Double, src: String, trust: Trust) -> MapPlace {
        MapPlace(id: id, name: name, categorySlug: "c", categoryName: "C", group: "g",
                 coordinate: GameCoordinate(x: x, y: y), area: nil, note: nil, trust: trust,
                 provenance: [Provenance(sourceID: src, attribution: src)])
    }

    @Test func mergesAcrossSourcesKeepsHighestTrust() {
        let merged = PlaceDeduper.merge([
            place("a", "Lou's  Restaurant", x: 100, y: 100, src: "s1", trust: .unverified),
            place("b", "lous restaurant", x: 103, y: 102, src: "s2", trust: .community)
        ])
        #expect(merged.count == 1)
        #expect(merged[0].id == "b")                       // il dato più affidabile resta principale
        #expect(merged[0].coordinate.x == 103)             // non sovrascritto dal meno affidabile
        #expect(Set(merged[0].provenance.map(\.sourceID)) == ["s1", "s2"])
    }

    @Test func keepsSameSourceNeighboursAndFarPlaces() {
        let merged = PlaceDeduper.merge([
            place("a", "Safe", x: 0, y: 0, src: "s1", trust: .community),
            place("b", "Safe", x: 2, y: 0, src: "s1", trust: .community),   // stessa fonte: oggetti diversi
            place("c", "Safe", x: 500, y: 0, src: "s2", trust: .community) // troppo lontano
        ])
        #expect(merged.count == 3)
    }

    @Test func realFixtureMergesOnlyTheCrossSourceDuplicate() throws {
        let all = try GTA6HelpParser.parsePlaces(from: fixture("places")).items
        let merged = PlaceDeduper.merge(all)
        #expect(merged.count == all.count - 1)
        #expect(merged.contains { $0.provenance.count == 2 })
    }

    @Test func changeSet() {
        struct R: Identifiable, Equatable { var id: Int; var v: String }
        let cs = ChangeSet<Int>.compute(old: [R(id: 1, v: "a"), R(id: 2, v: "b")], new: [R(id: 2, v: "B"), R(id: 3, v: "c")])
        #expect(cs.added == [3] && cs.removed == [1] && cs.changed == [2])
        #expect(ChangeSet<Int>.compute(old: [R(id: 1, v: "a")], new: [R(id: 1, v: "a")]).isEmpty)
    }
}

@Suite struct SearchTests {
    private func index() throws -> SearchIndex {
        var docs = try GTATownParser.parse(Vehicle.self, from: fixture("vehicles")).items.map(SearchDocuments.vehicle)
        docs += try GTATownParser.parse(Weapon.self, from: fixture("weapons")).items.map(SearchDocuments.weapon)
        docs += [
            SearchDocument(id: "place:1", kind: .place, title: "Southside Hair Salon", subtitle: "Hair salons", keywords: "Services"),
            SearchDocument(id: "place:2", kind: .place, title: "Safe", subtitle: "Safes · Vice-Dale County"),
            SearchDocument(id: "place:3", kind: .place, title: "Pfister Growler", subtitle: "Pfister · Sports")
        ]
        return SearchIndex(documents: docs)
    }

    @Test func caseInsensitivePrefixAndExact() throws {
        let i = try index()
        #expect(i.search("PFISTER GROWLER").first?.document.id == "place:3")
        #expect(i.search("growl").first?.document.id == "place:3")
        #expect(i.search("buff").first?.document.id.hasPrefix("vehicle:") == true)
    }

    @Test func italianSynonyms() throws {
        let i = try index()
        #expect(i.search("parrucchiere").first?.document.id == "place:1")
        #expect(i.search("cassa forte").first?.document.id == "place:2")
        #expect(i.search("armi").contains { $0.document.kind == .weapon })
    }

    @Test func typoToleranceOnlyWhenNoDirectMatch() throws {
        let i = try index()
        #expect(i.search("growlr").first?.document.id == "place:3")
        #expect(i.search("zzzzqq").isEmpty)
        #expect(i.search("").isEmpty)
    }

    @Test func groupedByKind() throws {
        let g = try index().grouped("buffalo")
        #expect(g.allSatisfy { !$0.hits.isEmpty })
        #expect(g.first?.kind == .vehicle)
    }

    @Test func normalizer() {
        #expect(TextNormalizer.normalize("  Café — Déjà-Vu!! ") == "cafe deja vu")
        #expect(TextNormalizer.key("Lou's Restaurant") == "lousrestaurant")
        #expect(TextNormalizer.editDistance("growler", "growlr", limit: 1) == 1)
        #expect(TextNormalizer.editDistance("abc", "xyz", limit: 1) == nil)
    }
}
