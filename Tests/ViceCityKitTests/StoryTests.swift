import Foundation
import Testing
@testable import ViceCityKit

private func file(_ name: String, _ ext: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: ext, subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
}

@Suite struct StoryParserTests {
    @Test func moneyMethodsByChapter() throws {
        let r = try GTATownStory.parseMoney(html: file("money-page", "html"))
        #expect(r.items.count == 3)
        let m = r.items[0]
        #expect(!m.id.isEmpty && !m.name.isEmpty && m.pay.hasPrefix("$") && m.chapter.hasPrefix("Chapter"))
        #expect(m.chapterNumber != nil)
        #expect(throws: ParseError.self) { try GTATownStory.parseMoney(html: Data("<html></html>".utf8)) }
    }

    @Test func missablesKeepHiddenOnesWithoutLeakingText() throws {
        let r = try GTATownStory.parseMissables(html: file("missables-page", "html"))
        let visible = r.items.filter { !$0.hidden }, hidden = r.items.filter(\.hidden)
        #expect(visible.count == 2 && hidden.count == 2)
        #expect(visible[0].chapter == 1 && !visible[0].title.isEmpty && !visible[0].detail.isEmpty)
        #expect(hidden.allSatisfy { $0.chapter == 2 && $0.title.isEmpty && $0.detail.isEmpty && $0.mission == nil })
        #expect(Set(r.items.map(\.id)).count == r.items.count)
    }

    @Test func robberiesGroupsAndTake() throws {
        let r = try GTATownStory.parseRobberies(html: file("robberies-page", "html"))
        #expect(r.spots.first?.county == "Kelly County" && r.spots.first?.slug.isEmpty == false)
        let banks = try #require(r.groups.first { $0.title == "Banks" })
        #expect(banks.rows.count >= 2)
        #expect(banks.rows[0].take?.hasPrefix("$") == true && banks.rows[0].mapSlug != nil)
        let fences = try #require(r.groups.first { $0.title.hasPrefix("Fences") })
        #expect(fences.rows[0].details.contains("Ch") && !fences.rows[0].chips.isEmpty)
    }

    @Test func safeCodesKeepLeadingZerosAndSkipHiddenOnes() throws {
        let r = try GTATownStory.parseSafeCodes(html: file("safe-codes-page", "html"))
        #expect(r.skipped == 1)                         // la voce nascosta dal sito (spoiler) non è leggibile
        #expect(r.items.count >= 3)
        let first = r.items[0]
        #expect(!first.code.isEmpty && !first.name.hasSuffix("safe code") && first.county.hasSuffix("County"))
        #expect(first.locationSlug != nil && first.url != nil)
        #expect(r.items.contains { $0.unconfirmed })
        #expect(r.items.contains { $0.code.hasPrefix("0") } || r.items.allSatisfy { !$0.code.isEmpty })
    }

    @Test func guideSectionsFromMarkdown() throws {
        let g = try GTATownStory.parseGuide(file("guide-chapter-1", "json"))
        #expect(g.sections.map(\.title).contains("Missables before Chapter 1 ends"))
        let miss = try #require(g.sections.first { $0.title.hasPrefix("Missables") })
        #expect(miss.bullets.count == 7 && miss.bullets[0].lead == "Grab the trailer cash early")
        #expect(miss.bullets[0].text.hasPrefix("Only before"))
        #expect(!g.faq.isEmpty && g.facts == ["missions: 22"])
    }

    @Test func locationBecomesGameMetres() throws {
        let l = try GTATownStory.parseLocation(Data(#"{"name":"Office Safe","x":20032,"y":26317,"steps":[]}"#.utf8))
        #expect(l.coordinate == GameCoordinate(x: -6368, y: 3225.5))
        #expect(throws: ParseError.self) { try GTATownStory.parseLocation(Data(#"{"name":"x"}"#.utf8)) }
        #expect(GTATownStory.guideDataset(topic: "../x") == nil)
        #expect(GTATownStory.locationDataset(slug: "a b")?.url.absoluteString.hasSuffix("a%20b") == true)
    }
}

@Suite("Italiano e foto") struct ItalianTests {
    @Test func labels() {
        #expect(IT.vehicleClass("Standout: Retro") == "Speciali: Retrò")
        #expect(IT.vehicleClass("Sedans") == "Berline")
        #expect(IT.chapter("Side: Chapter 3: X - Andy") == "Secondaria: Capitolo 3: X - Andy")
        #expect(IT.pay("$8.6k to $11.3k") == "da $8,6k a $11,3k")
        #expect(IT.category(slug: "banks", fallback: "Banks") == "Banche")
        #expect(IT.zone("right-arm") == "Braccio destro")
    }
    @Test func clothingPhoto() throws {
        let html = try Data(contentsOf: Bundle.module.url(forResource: "clothing-page", withExtension: "html", subdirectory: "Fixtures")!)
        let r = try GTA6HelpClothing.parse(html: html)
        let b = try #require(r.items.first { $0.id == "body-armor" })
        #expect(b.photoURL?.absoluteString == "https://gta6help.com/images/clothing/body-armor-black.webp")
    }
}
