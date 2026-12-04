import Foundation
import Testing
@testable import ViceCityKit

@Suite struct MapTilesTests {
    @Test func zoomSelection() {
        #expect(MapTiles.zoom(forPixelsPerMetre: 0.03) == 0)      // mondo intero
        #expect(MapTiles.zoom(forPixelsPerMetre: 1.0) == 5)
        #expect(MapTiles.zoom(forPixelsPerMetre: 5) == 5)         // limite dell'API
        #expect(MapTiles.zoom(forPixelsPerMetre: 0.25) == 3)      // mpp(3)=4 m/px
    }

    @Test func boundsAndURL() {
        let t = TileID(z: 0, x: 1, y: 1)
        let b = MapTiles.bounds(of: t)
        #expect(b.minX == -8192 && b.maxX == 0 && b.maxY == 8192 && b.minY == 0)
        let url = MapTiles.url(for: t).absoluteString
        #expect(url == "https://api.gtadb.org/staticmap?gta=6&x=-4096&y=4096&w=256&h=256&scale=0.03125")
        let z5 = MapTiles.url(for: TileID(z: 5, x: 0, y: 0)).absoluteString
        #expect(z5.hasSuffix("&scale=1") && z5.contains("x=-16256&y=16256"))
    }

    @Test func coveringClipsToLeonida() {
        let all = MapTiles.tiles(covering: GameRect(minX: -20000, minY: -20000, maxX: 20000, maxY: 20000), z: 2)
        #expect(!all.isEmpty && all.count < MapTiles.tilesPerSide(z: 2) * MapTiles.tilesPerSide(z: 2))
        // ogni tile restituito interseca Leonida (con margine)
        let lim = GameRect.leonida.expanded(by: 600)
        for t in all {
            let b = MapTiles.bounds(of: t)
            #expect(b.maxX > lim.minX && b.minX < lim.maxX && b.maxY > lim.minY && b.minY < lim.maxY)
        }
        #expect(MapTiles.tiles(covering: GameRect(minX: 5000, minY: 0, maxX: 6000, maxY: 100), z: 3).isEmpty)
        let center = MapTiles.tiles(covering: GameRect(minX: -10, minY: -10, maxX: 10, maxY: 10), z: 5)
        #expect(center.count == 4)
    }
}

@Suite struct ResourceCacheTests {
    private func tmp() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("rc-\(UUID().uuidString)") }
    private let url = URL(string: "https://example.invalid/a.jpg")!

    @Test func downloadsOnceThenServesFromDisk() async {
        let t = ScriptedTransport([.response(HTTPResponse(status: 200, data: Data("img".utf8)))])
        let dir = tmp(); defer { try? FileManager.default.removeItem(at: dir) }
        let c = ResourceCache(directory: dir, transport: t, sleep: { _ in })
        let a = await c.data(for: url)
        #expect(a == .downloaded(Data("img".utf8)))
        let b = await c.data(for: url)
        #expect(b == .cached(Data("img".utf8)))
        #expect(t.requests.count == 1)
        // nuova istanza (riavvio app): ancora dal disco, offline
        let c2 = ResourceCache(directory: dir, transport: ScriptedTransport([]), sleep: { _ in })
        #expect(await c2.cachedData(for: url) == Data("img".utf8))
    }

    @Test func rememembersMissingAndAvoidsRepeatedRequests() async {
        let t = ScriptedTransport([.response(HTTPResponse(status: 404, data: Data()))])
        let dir = tmp(); defer { try? FileManager.default.removeItem(at: dir) }
        let c = ResourceCache(directory: dir, transport: t, sleep: { _ in })
        #expect(await c.data(for: url) == .missing)
        #expect(await c.data(for: url) == .missing)
        #expect(t.requests.count == 1)
    }

    @Test func retriesOnceThenFails() async {
        let t = ScriptedTransport([.failure, .failure])
        let dir = tmp(); defer { try? FileManager.default.removeItem(at: dir) }
        let c = ResourceCache(directory: dir, transport: t, sleep: { _ in })
        guard case .failed = await c.data(for: url) else { Issue.record("atteso failed"); return }
        #expect(t.requests.count == 2)
        #expect(await c.cachedData(for: url) == nil)
    }

    @Test func firstAvailableFallsBackToNextCandidate() async {
        let u2 = URL(string: "https://example.invalid/b.jpg")!
        let t = ScriptedTransport([.response(HTTPResponse(status: 404, data: Data())), .response(HTTPResponse(status: 200, data: Data("b".utf8)))])
        let dir = tmp(); defer { try? FileManager.default.removeItem(at: dir) }
        let c = ResourceCache(directory: dir, transport: t, sleep: { _ in })
        let r = await c.firstAvailable([url, u2])
        #expect(r?.url == u2 && r?.data == Data("b".utf8))
    }

    @Test func evictsOldestWhenOverLimit() async throws {
        let big = Data(repeating: 1, count: 600)
        let steps: [ScriptedTransport.Step] = (0..<4).map { _ in .response(HTTPResponse(status: 200, data: big)) }
        let dir = tmp(); defer { try? FileManager.default.removeItem(at: dir) }
        let c = ResourceCache(directory: dir, transport: ScriptedTransport(steps), policy: .init(maxBytes: 2000), sleep: { _ in })
        let urls = (0..<4).map { URL(string: "https://example.invalid/\($0).bin")! }
        for u in urls { _ = await c.data(for: u); try await Task.sleep(nanoseconds: 20_000_000) }
        #expect(await c.sizeOnDisk() <= 2000)
        #expect(await c.cachedData(for: urls[3]) != nil)   // il più recente resta
    }

    @Test func keyIsStable() {
        #expect(ResourceCache.key(url) == ResourceCache.key(URL(string: "https://example.invalid/a.jpg")!))
        #expect(ResourceCache.key(url) != ResourceCache.key(URL(string: "https://example.invalid/b.jpg")!))
    }
}

@Suite struct DetailsTests {
    @Test func vehicleDetailParses() throws {
        let json = #"{"name":"'07 Bravado Buffalo","url":"https://gtatown.com/garage/vehicles/bravado-buffalo-07","based_on":["Dodge Charger"],"how_to_get":[{"method":"steal","text":"Steal from traffic.","vendor":null,"price":null,"map":[]}],"free_spawn":false,"note":null,"verified":true,"share_card":"https://gtatown.com/og/vehicle/bravado-buffalo-07.jpg","price":null,"edition":["standard"]}"#
        let d = try GTATownDetails.parseVehicle(Data(json.utf8))
        #expect(d.basedOn == ["Dodge Charger"] && d.howToGet?.first?.method == "steal")
        let imgs = GTATownDetails.vehicleImageCandidates(slug: "bravado-buffalo-07", shareCard: d.shareCard)
        #expect(imgs.count == 3 && imgs.last?.absoluteString.hasSuffix(".jpg") == true)
    }

    @Test func weaponDetailParses() throws {
        let json = #"{"name":"AdB FRA","url":"u","based_on":["FN FAL"],"where":[{"area":"Leonida","text":"Any gun store.","map":null}],"attachments":["Barrels"],"unlock":"Buy it"}"#
        let d = try GTATownDetails.parseWeapon(Data(json.utf8))
        #expect(d.where?.first?.area == "Leonida" && d.attachments == ["Barrels"])
    }

    @Test func landmarkParsing() throws {
        let json = #"{"results":[{"ig_address":"Dominion Hotel","ig_coordinates":[2001.0,908.1],"ig_photo":"https://x/ig.jpg","rl_address":"Cardozo South Beach","rl_coordinates":[25.7,-80.1],"rl_photo":"https://x/rl.jpg","types":["hotel"]}],"status":"OK"}"#
        let l = try #require(try GTADB.parseLandmark(Data(json.utf8)))
        #expect(l.igPhoto == "https://x/ig.jpg" && l.rlAddress == "Cardozo South Beach")
        #expect(GTADB.landmarkID(fromPlaceID: "gta6help:gtadb:L25") == "L25")
        #expect(GTADB.landmarkID(fromPlaceID: "gta6help:game:safes-1") == nil)
        #expect(GTADB.landmarkDataset(id: "L25")?.url.absoluteString == "https://api.gtadb.org/landmarks?gta=6&id=L25")
    }

    @Test func workshopLinking() {
        #expect(WorkshopLinker.workshopNames(fromSummary: "2000s Bravado sports sedan, modded at Vice Auto Customs.") == ["Vice Auto Customs"])
        #expect(WorkshopLinker.workshopNames(fromSummary: "Old coupe, modded at Stockyard Speedshop or Rideout Customs.") == ["Stockyard Speedshop", "Rideout Customs"])
        #expect(WorkshopLinker.workshopNames(fromSummary: "No mention here.").isEmpty)
        let shop = MapPlace(id: "p", name: "Vice Auto Customs", categorySlug: "mod-shops", categoryName: "Mod shops", group: "Cars and travel",
                            coordinate: GameCoordinate(x: 1, y: 2), area: nil, note: nil, trust: .community, provenance: [])
        let other = MapPlace(id: "q", name: "Vice Auto Customs", categorySlug: "garages", categoryName: "Garages", group: "Cars and travel",
                             coordinate: GameCoordinate(x: 9, y: 9), area: nil, note: nil, trust: .community, provenance: [])
        #expect(WorkshopLinker.workshops(named: "vice auto  customs", in: [shop, other]).map(\.id) == ["p"])
    }

    @Test func realVehicleSummariesLinkToRealWorkshops() throws {
        let vehicles = try GTATownParser.parse(Vehicle.self, from: fixture("vehicles")).items
        let names = vehicles.flatMap { WorkshopLinker.workshopNames(fromSummary: $0.summary) }
        #expect(names.contains("Vice Auto Customs"))
    }
}

@Suite struct ViceCityTests {
    private let page = #"{"data":[{"id":"heist.all-that-glitters","type":"heist","slug":"all-that-glitters","name":"All That Glitters","summary":null,"attributes":{"kind":"jewel","take_min":9000,"take_max":20000,"security":"medium","position":{"x":-297,"y":94},"price":{"en":"x","fr":"y"}},"relations":[],"reliability":"community","spoiler":false,"verified_in_game":false,"sources":[{"url":"https://www.gtabase.com/gta-6/map/","site":"gtabase.com"}],"url":"https://vice-city.app/heists#all-that-glitters","updated_at":"2026-12-04"},{"broken":true}],"meta":{"total":2},"links":{"next":null,"next_cursor":"abc"}}"#

    @Test func parsesPageLossily() throws {
        let p = try ViceCityParser.parsePage(Data(page.utf8))
        #expect(p.entries.count == 1 && p.skipped == 1 && p.total == 2 && p.nextCursor == "abc")
        let e = p.entries[0]
        #expect(e.number("take_max") == 20000 && e.text("security") == "medium")
        #expect(e.text("price") == "x")                           // oggetto tradotto -> en
        #expect(e.position == GameCoordinate(x: -297, y: 94))
        #expect(e.provenance.attribution == "Data: vice-city.app")
        #expect(e.verifiedInGame == false && e.isSpoiler == false)
    }

    @Test func syncRespectsQuotaAndResumes() async throws {
        func resp(next: String?, remaining: Int) -> ScriptedTransport.Step {
            let body = #"{"data":[{"id":"o.\#(next ?? "last")","type":"outfit","slug":"s","name":"N","attributes":{}}],"meta":{"total":2},"links":{"next_cursor":\#(next.map { "\"\($0)\"" } ?? "null")}}"#
            return .response(HTTPResponse(status: 200, data: Data(body.utf8), headers: ["ratelimit-remaining": String(remaining)]))
        }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("vc-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = FileVCStateStore(directory: dir)
        let t1 = ScriptedTransport([resp(next: "c2", remaining: 0)])
        let r1 = await ViceCitySync(transport: t1, store: store).sync(apiKey: "k", collections: [.outfits])
        #expect(r1.requests == 1 && r1.newEntries == 1 && r1.stoppedBy == "quota")
        #expect(t1.requests[0]["x-api-key"] == "k")
        let st = store.load(.outfits)
        #expect(st.nextCursor == "c2" && !st.complete)
        // giorno dopo: riprende dal cursore e completa
        let t2 = ScriptedTransport([resp(next: nil, remaining: 3)])
        let r2 = await ViceCitySync(transport: t2, store: store).sync(apiKey: "k", collections: [.outfits])
        #expect(r2.stoppedBy == nil && store.load(.outfits).complete && store.load(.outfits).entries.count == 2)
        // completa e recente: nessuna richiesta
        let t3 = ScriptedTransport([])
        let r3 = await ViceCitySync(transport: t3, store: store).sync(apiKey: "k", collections: [.outfits])
        #expect(r3.requests == 0)
    }

    @Test func invalidKeyStops() async {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("vc-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let r = await ViceCitySync(transport: ScriptedTransport([.response(HTTPResponse(status: 401, data: Data()))]),
                                   store: FileVCStateStore(directory: dir)).sync(apiKey: "bad")
        #expect(r.stoppedBy == "chiave non valida" && r.newEntries == 0)
    }
}
