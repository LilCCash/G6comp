import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - Trasporto

public struct HTTPResponse: Sendable {
    public var status: Int
    public var data: Data
    public var headers: [String: String]   // chiavi in minuscolo
    public init(status: Int, data: Data, headers: [String: String] = [:]) {
        self.status = status; self.data = data; self.headers = headers
    }
}

public protocol HTTPTransport: Sendable {
    func get(_ url: URL, headers: [String: String], timeout: TimeInterval) async throws -> HTTPResponse
}

public struct URLSessionTransport: HTTPTransport {
    public init() {}

    public func get(_ url: URL, headers: [String: String], timeout: TimeInterval) async throws -> HTTPResponse {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        var h: [String: String] = [:]
        for (k, v) in http.allHeaderFields { h[String(describing: k).lowercased()] = String(describing: v) }
        return HTTPResponse(status: http.statusCode, data: data, headers: h)
    }
}

// MARK: - Cache su disco

public struct DatasetStatus: Codable, Hashable, Sendable {
    public var datasetID: String
    public var lastAttempt: Date?
    public var lastSuccess: Date?
    public var lastError: String?
    public var etag: String?
    public var lastModified: String?
    public var bytes: Int
    public var recordCount: Int?
    public var upstreamUpdated: String?

    public init(datasetID: String) {
        self.datasetID = datasetID; bytes = 0
    }
}

public protocol DatasetStore: Sendable {
    func read(_ id: String) throws -> (data: Data, status: DatasetStatus)?
    func writeData(_ id: String, data: Data, status: DatasetStatus) throws
    func writeStatus(_ id: String, status: DatasetStatus) throws
}

public struct FileDatasetStore: DatasetStore {
    public let directory: URL
    public init(directory: URL) { self.directory = directory }

    private func dataURL(_ id: String) -> URL { directory.appendingPathComponent(id + ".json") }
    private func metaURL(_ id: String) -> URL { directory.appendingPathComponent(id + ".meta.json") }

    public func read(_ id: String) throws -> (data: Data, status: DatasetStatus)? {
        guard let data = try? Data(contentsOf: dataURL(id)), !data.isEmpty else { return nil }
        let status = (try? JSONDecoder().decode(DatasetStatus.self, from: Data(contentsOf: metaURL(id)))) ?? DatasetStatus(datasetID: id)
        return (data, status)
    }

    public func writeData(_ id: String, data: Data, status: DatasetStatus) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: dataURL(id), options: .atomic)
        try writeStatus(id, status: status)
    }

    public func writeStatus(_ id: String, status: DatasetStatus) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(status).write(to: metaURL(id), options: .atomic)
    }
}

// MARK: - Source Manager

public struct LoadResult: Sendable {
    public enum Outcome: Sendable, Equatable {
        case downloaded          // dati nuovi dalla rete
        case notModified         // 304: la cache è ancora valida
        case cacheFresh          // cache più recente dell'intervallo minimo: nessuna richiesta
        case offlineCache(String) // rete non disponibile: usata la cache (messaggio d'errore)
        case failed(String)      // nessun dato disponibile
    }
    public var data: Data?
    public var status: DatasetStatus
    public var outcome: Outcome
}

/// Unico punto di accesso alla rete per i dataset. Cache locale, richieste condizionali (ETag /
/// Last-Modified), intervallo minimo per dataset, retry con backoff, coalescenza delle richieste
/// concorrenti. Non sovrascrive mai la cache con una risposta vuota o in errore.
public actor SourceManager {
    private let transport: HTTPTransport
    private let store: DatasetStore
    private let now: @Sendable () -> Date
    private let sleep: @Sendable (TimeInterval) async -> Void
    private let maxRetries: Int
    private let timeout: TimeInterval
    private var inFlight: [String: Task<LoadResult, Never>] = [:]

    public init(
        transport: HTTPTransport = URLSessionTransport(),
        store: DatasetStore,
        maxRetries: Int = 2,
        timeout: TimeInterval = 20,
        now: @escaping @Sendable () -> Date = { Date() },
        sleep: @escaping @Sendable (TimeInterval) async -> Void = { try? await Task.sleep(nanoseconds: UInt64($0 * 1_000_000_000)) }
    ) {
        self.transport = transport; self.store = store; self.maxRetries = maxRetries
        self.timeout = timeout; self.now = now; self.sleep = sleep
    }

    /// Solo cache, nessuna rete (avvio offline).
    public func cached(_ dataset: DatasetDescriptor) -> LoadResult? {
        guard let c = try? store.read(dataset.id) else { return nil }
        return LoadResult(data: c.data, status: c.status, outcome: .cacheFresh)
    }

    public func load(_ dataset: DatasetDescriptor, force: Bool = false) async -> LoadResult {
        if let running = inFlight[dataset.id] { return await running.value }
        let task = Task { await self.fetch(dataset, force: force) }
        inFlight[dataset.id] = task
        let result = await task.value
        inFlight[dataset.id] = nil
        return result
    }

    private func fetch(_ ds: DatasetDescriptor, force: Bool) async -> LoadResult {
        let cache = try? store.read(ds.id)
        var status = cache?.status ?? DatasetStatus(datasetID: ds.id)

        if !force, let cache, let last = status.lastSuccess, now().timeIntervalSince(last) < ds.minRefreshInterval {
            return LoadResult(data: cache.data, status: status, outcome: .cacheFresh)
        }

        var headers = ["Accept": "application/json", "User-Agent": "ViceCityCompanion/1.0 (personal fan app)"]
        if cache != nil {
            if let etag = status.etag { headers["If-None-Match"] = etag }
            if let lm = status.lastModified { headers["If-Modified-Since"] = lm }
        }

        status.lastAttempt = now()
        var lastError = "errore sconosciuto"
        for attempt in 0...maxRetries {
            do {
                let r = try await transport.get(ds.url, headers: headers, timeout: timeout)
                switch r.status {
                case 200:
                    guard !r.data.isEmpty else { lastError = "risposta vuota"; break }
                    status.lastSuccess = now(); status.lastError = nil
                    status.etag = r.headers["etag"]; status.lastModified = r.headers["last-modified"]
                    status.bytes = r.data.count
                    try? store.writeData(ds.id, data: r.data, status: status)
                    return LoadResult(data: r.data, status: status, outcome: .downloaded)
                case 304:
                    guard let cache else { lastError = "304 senza cache"; break }
                    status.lastSuccess = now(); status.lastError = nil
                    try? store.writeStatus(ds.id, status: status)
                    return LoadResult(data: cache.data, status: status, outcome: .notModified)
                case 429, 500...599:
                    lastError = "HTTP \(r.status)"
                    if attempt < maxRetries {
                        let wait = r.headers["retry-after"].flatMap(TimeInterval.init).map { min($0, 60) } ?? pow(2, Double(attempt + 1))
                        await sleep(wait)
                    }
                    continue
                default:
                    lastError = "HTTP \(r.status)"
                    return finishWithError(ds, status: status, cache: cache?.data, error: lastError)
                }
            } catch {
                lastError = error.localizedDescription
                if attempt < maxRetries { await sleep(pow(2, Double(attempt + 1))) }
                continue
            }
            break
        }
        return finishWithError(ds, status: status, cache: cache?.data, error: lastError)
    }

    private func finishWithError(_ ds: DatasetDescriptor, status: DatasetStatus, cache: Data?, error: String) -> LoadResult {
        var s = status
        s.lastError = error
        try? store.writeStatus(ds.id, status: s)
        if let cache { return LoadResult(data: cache, status: s, outcome: .offlineCache(error)) }
        return LoadResult(data: nil, status: s, outcome: .failed(error))
    }
}
