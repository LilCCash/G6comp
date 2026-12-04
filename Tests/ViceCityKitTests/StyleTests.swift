import Foundation
import Testing
@testable import ViceCityKit

private func page(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "html", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
}

@Suite struct StyleParserTests {
    @Test func clothingCatalogResolvesBrandsAndStores() throws {
        let r = try GTA6HelpClothing.parse(html: page("clothing-page"))
        #expect(r.items.count == 5)
        #expect(r.skipped == 1)                       // la scheda priva di campi obbligatori è contata, non fatale
        let bandana = try #require(r.items.first { $0.id == "bandana" })
        #expect(bandana.name == "Bandana" && bandana.type == "headwear")
        #expect(bandana.fits(.jason) && bandana.fits(.lucia))
        #expect(bandana.minPrice == 23 && bandana.maxPrice == 75)
        #expect(bandana.stores.count == 16 && bandana.stores.contains("Iron & Oak"))
        #expect(bandana.typeTitle == "Cappelli")
        let vr = try #require(r.items.first { $0.id == "vr-headset" })
        #expect(vr.how == "wardrobe" && vr.stores.isEmpty && vr.minPrice == nil)
        let adorn = try #require(r.items.first { $0.id == "adorn-bandana" })
        #expect(adorn.brand == "Adorn")
    }

    @Test func clothingRejectsPagesWithoutCatalog() {
        #expect(throws: ParseError.self) { try GTA6HelpClothing.parse(html: Data("<html></html>".utf8)) }
        #expect(throws: ParseError.self) { try GTA6HelpClothing.parse(html: Data()) }
    }

    @Test func beautyListsHairAndTattoos() throws {
        let r = try GTATownBeauty.parse(html: page("beauty-page"))
        #expect(r.skipped == 1)
        #expect(Set(r.items.map(\.kind)) == Set(BeautyKind.allCases))
        let hair = try #require(r.items.first { $0.kind == .hairstyle })
        #expect(hair.price != nil && !hair.places.isEmpty && !hair.who.isEmpty)
        let tattoo = try #require(r.items.first { $0.kind == .tattoo })
        #expect(tattoo.zone != nil && tattoo.price != nil && tattoo.places.count == 1)
        #expect(Set(r.items.map(\.id)).count == r.items.count)   // id univoci
    }

    @Test func vehicleCatalogHasShopAndGroupedParts() throws {
        let c = try GTATownGarage.parseCatalog(html: page("vehicle-page"))
        #expect(c.shops.first?.name == "Euroform Automotive")
        #expect(c.summary?.contains("86 parts") == true)
        #expect(c.groups.first?.title == "Front bumpers")
        #expect(c.groups.first?.parts.first == VehiclePart(name: "Angled Canards", price: 600))
        let spoilers = try #require(c.groups.first { $0.id == "spoilers" })
        #expect(spoilers.parts.contains(VehiclePart(name: "Modern Tall Wing", price: 2355)))   // prezzi con virgola
        #expect(throws: ParseError.self) { try GTATownGarage.parseCatalog(html: Data("<html></html>".utf8)) }
    }

    @Test func buildsListAndDetail() throws {
        let list = try GTATownGarage.parseBuilds(html: page("builds-page"))
        #expect(list.items.count == 3 && list.skipped == 0)
        let first = list.items[0]
        #expect(first.id.hasPrefix("seed-") && !first.vehicleSlug.isEmpty && !first.title.isEmpty)
        #expect(first.url?.absoluteString == "https://gtatown.com/garage/builds/\(first.id)")
        let d = try GTATownGarage.parseBuildDetail(html: page("build-page"))
        #expect(d.title == "Satin black Pegassi Vitello")
        #expect(d.credit == "Build by Digital Car Addict on YouTube")
        #expect(d.paint == ["Satin black"])
        #expect(d.wheels == "Center-lock wheels, satin black, 18 in")
        #expect(d.parts.count == 6 && d.parts[1].priceLabel == "from $185" && d.parts[0].priceLabel == nil)
    }

    @Test func datasetsAskForHTML() {
        #expect(GTATownGarage.vehiclePageDataset(slug: "pegassi-vitello")?.accept == "text/html")
        #expect(SourceCatalog.dataset("gta6help.clothing")?.accept == "text/html")
        #expect(SourceCatalog.dataset("gta6help.places")?.accept == "application/json")
    }
}

@Suite struct HubTests {
    @Test func secretsHubKeepsStatusAndLinksOut() throws {
        let r = try GTA6HelpHub.parse(html: page("hub-secrets"), section: "secrets")
        #expect(r.items.count == 3)
        let a = r.items[0]
        #expect(a.slug == "gta-6-old-goliath-tree" && a.title.contains("Old Goliath"))
        #expect(a.status == "Reported" && a.statusTitle.contains("non confermato"))
        #expect(a.date == "2026-12-04" && a.summary?.isEmpty == false)
        #expect(a.url?.absoluteString == "https://gta6help.com/secrets/gta-6-old-goliath-tree/")
        #expect(throws: ParseError.self) { try GTA6HelpHub.parse(html: Data("<html></html>".utf8), section: "secrets") }
        #expect(GTA6HelpHub.dataset(section: "../etc") == nil)
    }
}
