import Foundation
import Testing
@testable import ViceCityKit

final class MemoryStore: DatasetStore, @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String: (Data, DatasetStatus)] = [:]
    func read(_ id: String) throws -> (data: Data, status: DatasetStatus)? {
        lock.lock(); defer { lock.unlock() }
        return items[id].map { ($0.0, $0.1) }
    }
    func writeData(_ id: String, data: Data, status: DatasetStatus) throws {
        lock.lock(); defer { lock.unlock() }; items[id] = (data, status)
    }
    func writeStatus(_ id: String, status: DatasetStatus) throws {
        lock.lock(); defer { lock.unlock() }
        if let cur = items[id] { items[id] = (cur.0, status) }
    }
}

/// Trasporto finto: risponde con una sequenza di esiti e registra le richieste.
final class ScriptedTransport: HTTPTransport, @unchecked Sendable {
    enum Step { case response(HTTPResponse), failure }
    private let lock = NSLock()
    private var steps: [Step]
    private(set) var requests: [[String: String]] = []
    init(_ steps: [Step]) { self.steps = steps }

    func get(_ url: URL, headers: [String: String], timeout: TimeInterval) async throws -> HTTPResponse {
        let step: Step = lock.withLock {
            requests.append(headers)
            return steps.isEmpty ? .failure : steps.removeFirst()
        }
        switch step {
        case .response(let r): return r
        case .failure: throw URLError(.notConnectedToInternet)
        }
    }
}

final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var t = Date(timeIntervalSince1970: 1_800_000_000)
    var now: Date { lock.withLock { t } }
    func advance(_ s: TimeInterval) { lock.withLock { t = t.addingTimeInterval(s) } }
}

@Suite struct SourceManagerTests {
    let ds = DatasetDescriptor(id: "t.data", sourceID: "t", url: URL(string: "https://example.invalid/d.json")!, minRefreshInterval: 3600)
    let body = Data(#"{"entries":[]}"#.utf8)

    private func make(_ steps: [ScriptedTransport.Step], clock: Clock = Clock(), store: MemoryStore = MemoryStore())
        -> (SourceManager, ScriptedTransport, Clock, MemoryStore) {
        let t = ScriptedTransport(steps)
        let m = SourceManager(transport: t, store: store, maxRetries: 2,
                              now: { clock.now }, sleep: { _ in })
        return (m, t, clock, store)
    }

    private func ok(etag: String? = "\"v1\"") -> ScriptedTransport.Step {
        .response(HTTPResponse(status: 200, data: body, headers: etag.map { ["etag": $0] } ?? [:]))
    }

    @Test func downloadsThenServesFreshCacheWithoutNetwork() async {
        let (m, t, _, _) = make([ok()])
        let first = await m.load(ds)
        #expect(first.outcome == .downloaded && first.data == body)
        let second = await m.load(ds)
        #expect(second.outcome == .cacheFresh)
        #expect(t.requests.count == 1)
    }

    @Test func conditionalRequestAndNotModified() async {
        let (m, t, clock, _) = make([ok(), .response(HTTPResponse(status: 304, data: Data()))])
        _ = await m.load(ds)
        clock.advance(7200)
        let r = await m.load(ds)
        #expect(r.outcome == .notModified && r.data == body)
        #expect(t.requests[1]["If-None-Match"] == "\"v1\"")
        #expect(r.status.lastSuccess == clock.now)
    }

    @Test func retriesServerErrorsThenSucceeds() async {
        let (m, t, _, _) = make([.response(HTTPResponse(status: 503, data: Data())), .failure, ok()])
        let r = await m.load(ds)
        #expect(r.outcome == .downloaded)
        #expect(t.requests.count == 3)
    }

    @Test func offlineFallsBackToCacheAndKeepsIt() async {
        let (m, _, clock, store) = make([ok(), .failure, .failure, .failure])
        _ = await m.load(ds)
        clock.advance(7200)
        let r = await m.load(ds)
        guard case .offlineCache = r.outcome else { Issue.record("atteso offlineCache, ottenuto \(r.outcome)"); return }
        #expect(r.data == body)
        #expect(r.status.lastError != nil)
        #expect(((try? store.read(ds.id)) ?? nil)?.data == body)
    }

    @Test func emptyOrClientErrorNeverOverwritesCache() async {
        let (m, _, clock, store) = make([ok(), .response(HTTPResponse(status: 200, data: Data())), .response(HTTPResponse(status: 404, data: Data()))])
        _ = await m.load(ds)
        clock.advance(7200)
        let a = await m.load(ds)
        guard case .offlineCache = a.outcome else { Issue.record("vuoto: \(a.outcome)"); return }
        let b = await m.load(ds, force: true)
        guard case .offlineCache(let msg) = b.outcome else { Issue.record("404: \(b.outcome)"); return }
        #expect(msg == "HTTP 404")
        #expect(((try? store.read(ds.id)) ?? nil)?.data == body)
    }

    @Test func failsWithoutCache() async {
        let (m, _, _, _) = make([.failure, .failure, .failure])
        let r = await m.load(ds)
        guard case .failed = r.outcome else { Issue.record("atteso failed"); return }
        #expect(r.data == nil)
    }

    @Test func forceBypassesInterval() async {
        let (m, t, _, _) = make([ok(), ok(etag: "\"v2\"")])
        _ = await m.load(ds)
        let r = await m.load(ds, force: true)
        #expect(r.outcome == .downloaded && r.status.etag == "\"v2\"")
        #expect(t.requests.count == 2)
    }

    @Test func fileStoreRoundTrip() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("vck-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = FileDatasetStore(directory: dir)
        var st = DatasetStatus(datasetID: "x"); st.etag = "e"; st.bytes = 3
        try store.writeData("x", data: Data("abc".utf8), status: st)
        let r = try #require(try store.read("x"))
        #expect(r.data == Data("abc".utf8) && r.status.etag == "e")
        #expect(try store.read("missing") == nil)
    }

    @Test func catalogEndpointsAreVerifiedHTTPS() {
        #expect(SourceCatalog.datasets.allSatisfy { $0.url.scheme == "https" })
        #expect(SourceCatalog.dataset("gtatown.vehicles")?.url.absoluteString == "https://gtatown.com/creators/data/vehicles.json")
        let ids = Set(SourceCatalog.sources.map(\.id))
        #expect(SourceCatalog.datasets.allSatisfy { ids.contains($0.sourceID) })
        #expect(SourceCatalog.sources.first { $0.id == "vice-city-app" }?.enabledByDefault == false)
    }
}
