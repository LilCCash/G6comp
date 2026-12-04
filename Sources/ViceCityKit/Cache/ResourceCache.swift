import Foundation

public enum ResourceResult: Sendable, Equatable {
    case cached(Data)
    case downloaded(Data)
    case missing            // 404/410 (ricordato per qualche giorno: niente richieste ripetute)
    case failed(String)

    public var data: Data? {
        switch self {
        case .cached(let d), .downloaded(let d): return d
        default: return nil
        }
    }
}

/// Cache su disco per risorse binarie scaricate su richiesta (immagini, tile della mappa).
/// Nulla è incluso nell'app: ogni file viene scaricato solo quando serve e poi riusato offline.
/// Dedup delle richieste concorrenti, limite di richieste parallele, negative-cache per i 404,
/// eviction LRU quando si supera `maxBytes`.
public actor ResourceCache {
    public struct Policy: Sendable {
        public var maxBytes: Int
        public var maxConcurrent: Int
        public var missTTL: TimeInterval
        public var timeout: TimeInterval
        public init(maxBytes: Int = 250_000_000, maxConcurrent: Int = 4, missTTL: TimeInterval = 7 * 86_400, timeout: TimeInterval = 20) {
            self.maxBytes = maxBytes; self.maxConcurrent = maxConcurrent; self.missTTL = missTTL; self.timeout = timeout
        }
    }

    private let directory: URL
    private let transport: HTTPTransport
    private let policy: Policy
    private let now: @Sendable () -> Date
    private let sleep: @Sendable (TimeInterval) async -> Void
    private var inFlight: [String: Task<ResourceResult, Never>] = [:]
    private var running = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var totalBytes: Int?

    public init(
        directory: URL,
        transport: HTTPTransport = URLSessionTransport(),
        policy: Policy = Policy(),
        now: @escaping @Sendable () -> Date = { Date() },
        sleep: @escaping @Sendable (TimeInterval) async -> Void = { try? await Task.sleep(nanoseconds: UInt64($0 * 1_000_000_000)) }
    ) {
        self.directory = directory; self.transport = transport; self.policy = policy; self.now = now; self.sleep = sleep
    }

    // MARK: API

    /// Solo disco (nessuna rete).
    public func cachedData(for url: URL) -> Data? {
        let file = path(url, "bin")
        guard let d = try? Data(contentsOf: file), !d.isEmpty else { return nil }
        return d
    }

    public func data(for url: URL, headers: [String: String] = [:]) async -> ResourceResult {
        if let d = cachedData(for: url) { return .cached(d) }
        if isMissRemembered(url) { return .missing }
        let key = Self.key(url)
        if let running = inFlight[key] { return await running.value }
        let task = Task { await self.download(url, headers: headers) }
        inFlight[key] = task
        let r = await task.value
        inFlight[key] = nil
        return r
    }

    /// Prova le URL in ordine e ritorna la prima disponibile (es. immagine dedicata, poi scheda generica).
    public func firstAvailable(_ urls: [URL]) async -> (url: URL, data: Data)? {
        for u in urls {
            if let d = await data(for: u).data { return (u, d) }
        }
        return nil
    }

    public func clear() {
        try? FileManager.default.removeItem(at: directory)
        totalBytes = 0
    }

    public func sizeOnDisk() -> Int { currentTotal() }

    // MARK: Interni

    public static func key(_ url: URL) -> String {
        // FNV-1a 64 bit: stabile tra avvii e piattaforme (Hasher di Swift non lo è).
        var h: UInt64 = 0xcbf29ce484222325
        for b in url.absoluteString.utf8 { h ^= UInt64(b); h = h &* 0x100000001b3 }
        return String(h, radix: 16)
    }

    private func path(_ url: URL, _ ext: String) -> URL { directory.appendingPathComponent(Self.key(url) + "." + ext) }

    private func isMissRemembered(_ url: URL) -> Bool {
        let f = path(url, "miss")
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: f.path),
              let date = attrs[.modificationDate] as? Date else { return false }
        return now().timeIntervalSince(date) < policy.missTTL
    }

    private func acquire() async {
        if running < policy.maxConcurrent { running += 1; return }
        await withCheckedContinuation { waiters.append($0) }
    }

    private func release() {
        if !waiters.isEmpty { waiters.removeFirst().resume() } else { running -= 1 }
    }

    private func download(_ url: URL, headers: [String: String]) async -> ResourceResult {
        await acquire()
        defer { release() }
        var h = headers
        h["User-Agent"] = h["User-Agent"] ?? "ViceCityCompanion/1.0 (personal fan app)"
        var lastError = "errore sconosciuto"
        for attempt in 0...1 {
            do {
                let r = try await transport.get(url, headers: h, timeout: policy.timeout)
                switch r.status {
                case 200:
                    guard !r.data.isEmpty else { return .failed("risposta vuota") }
                    store(r.data, url)
                    return .downloaded(r.data)
                case 404, 410:
                    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    try? Data().write(to: path(url, "miss"))
                    return .missing
                case 429, 500...599:
                    lastError = "HTTP \(r.status)"
                    if attempt == 0 { await sleep(1.5) }
                default:
                    return .failed("HTTP \(r.status)")
                }
            } catch {
                lastError = error.localizedDescription
                if attempt == 0 { await sleep(1.5) }
            }
        }
        return .failed(lastError)
    }

    private func store(_ data: Data, _ url: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: path(url, "bin"), options: .atomic)
        totalBytes = currentTotal() + data.count
        if let t = totalBytes, t > policy.maxBytes { evict() }
    }

    private func currentTotal() -> Int {
        if let t = totalBytes { return t }
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        let t = files.reduce(0) { $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        totalBytes = t
        return t
    }

    private func evict() {
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey]
        let files = ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys)) ?? [])
            .filter { $0.pathExtension == "bin" }
        var entries: [(URL, Int, Date)] = files.map {
            let v = try? $0.resourceValues(forKeys: Set(keys))
            return ($0, v?.fileSize ?? 0, v?.contentModificationDate ?? .distantPast)
        }
        entries.sort { $0.2 < $1.2 }
        var total = entries.reduce(0) { $0 + $1.1 }
        let target = policy.maxBytes * 8 / 10
        for e in entries where total > target {
            try? FileManager.default.removeItem(at: e.0)
            total -= e.1
        }
        totalBytes = total
    }
}
