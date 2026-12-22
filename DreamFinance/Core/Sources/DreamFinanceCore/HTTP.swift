import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, Int)
}

public struct URLSessionTransport: HTTPTransport {
    public init() {}
    public func send(_ request: URLRequest) async throws -> (Data, Int) {
        try await withCheckedThrowingContinuation { continuation in
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error { return continuation.resume(throwing: error) }
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                continuation.resume(returning: (data ?? Data(), status))
            }.resume()
        }
    }
}

/// 滑動視窗限流，避免超過各資料來源的免費額度。
public actor RateLimiter {
    private let limit: Int
    private let window: TimeInterval
    private var stamps: [Date] = []
    public init(limit: Int, window: TimeInterval) { self.limit = limit; self.window = window }
    public func acquire(now: Date = Date()) -> Bool {
        stamps.removeAll { now.timeIntervalSince($0) >= window }
        guard stamps.count < limit else { return false }
        stamps.append(now)
        return true
    }
}

public struct CachedPayload: Sendable {
    public let data: Data
    public let storedAt: Date
}

/// 記憶體＋磁碟快取。
public actor ResponseCache {
    private var memory: [String: CachedPayload] = [:]
    private let directory: URL?
    public init(directory: URL? = nil) {
        self.directory = directory
        if let directory { try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true) }
    }

    // FNV-1a：跨啟動穩定的檔名
    private func file(_ key: String) -> URL? {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in key.utf8 { hash = (hash ^ UInt64(byte)) &* 0x100000001b3 }
        return directory?.appendingPathComponent(String(hash, radix: 16) + ".cache")
    }

    public func get(_ key: String) -> CachedPayload? {
        if let hit = memory[key] { return hit }
        guard let url = file(key), let data = try? Data(contentsOf: url),
              let date = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        else { return nil }
        let payload = CachedPayload(data: data, storedAt: date)
        memory[key] = payload
        return payload
    }

    public func set(_ key: String, _ data: Data, now: Date = Date()) {
        memory[key] = CachedPayload(data: data, storedAt: now)
        if let url = file(key) { try? data.write(to: url, options: .atomic) }
    }

    public func clear() {
        memory = [:]
        if let directory {
            try? FileManager.default.removeItem(at: directory)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }
}

public struct Fetched: Sendable {
    public let data: Data
    public let fetchedAt: Date
    public let isStale: Bool
}

/// 有快取、限流與失效備援的 GET。金鑰一律放在標頭，不進快取鍵或網址。
public struct APIClient: Sendable {
    public let name: String
    let transport: HTTPTransport
    let cache: ResponseCache
    let limiter: RateLimiter

    public init(name: String, transport: HTTPTransport, cache: ResponseCache, limiter: RateLimiter) {
        self.name = name; self.transport = transport; self.cache = cache; self.limiter = limiter
    }

    public func get(_ base: String, query: [(String, String)] = [], headers: [String: String] = [:],
                    ttl: TimeInterval, validate: @Sendable (Data) -> Bool = { _ in true }) async throws -> Fetched {
        var components = URLComponents(string: base)!
        if !query.isEmpty { components.queryItems = query.map { URLQueryItem(name: $0.0, value: $0.1) } }
        let url = components.url!
        let key = url.absoluteString
        let cached = await cache.get(key)
        if let cached, Date().timeIntervalSince(cached.storedAt) < ttl {
            return Fetched(data: cached.data, fetchedAt: cached.storedAt, isStale: false)
        }
        do {
            guard await limiter.acquire() else { throw DataError.rateLimited(name) }
            var request = URLRequest(url: url, timeoutInterval: 20)
            headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
            let (data, status): (Data, Int)
            do { (data, status) = try await transport.send(request) }
            catch { throw DataError.network(name) }
            switch status {
            case 200: break
            case 401, 403: throw DataError.unauthorized(name)
            case 402, 429: throw DataError.rateLimited(name)
            default: throw DataError.server(name, status)
            }
            guard !data.isEmpty else { throw DataError.empty(name) }
            guard validate(data) else { throw DataError.invalidData(name) }
            await cache.set(key, data)
            return Fetched(data: data, fetchedAt: Date(), isStale: false)
        } catch let error as DataError {
            // 金鑰問題不以舊資料掩蓋
            if let cached, !(error == .unauthorized(name)) {
                return Fetched(data: cached.data, fetchedAt: cached.storedAt, isStale: true)
            }
            throw error
        }
    }
}
