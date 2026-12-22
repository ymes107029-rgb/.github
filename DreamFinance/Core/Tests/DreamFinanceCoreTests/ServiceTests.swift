import XCTest
@testable import DreamFinanceCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

final class StubTransport: HTTPTransport, @unchecked Sendable {
    var responses: [(String, Int)]
    var requests: [URLRequest] = []
    init(_ responses: [(String, Int)]) { self.responses = responses }
    func send(_ request: URLRequest) async throws -> (Data, Int) {
        requests.append(request)
        guard !responses.isEmpty else { throw URLError(.notConnectedToInternet) }
        let r = responses.removeFirst()
        return (Data(r.0.utf8), r.1)
    }
}

final class ServiceTests: XCTestCase {
    func client(_ stub: StubTransport, cache: ResponseCache = ResponseCache(), limit: Int = 10) -> APIClient {
        APIClient(name: "X", transport: stub, cache: cache, limiter: RateLimiter(limit: limit, window: 60))
    }

    func testCacheHitAndStaleFallback() async throws {
        let stub = StubTransport([("[1]", 200)])
        let api = client(stub)
        let first = try await api.get("https://example.com/a", ttl: 60)
        let second = try await api.get("https://example.com/a", ttl: 60)
        XCTAssertFalse(first.isStale)
        XCTAssertFalse(second.isStale)
        XCTAssertEqual(stub.requests.count, 1)
        let offline = try await api.get("https://example.com/a", ttl: 0)
        XCTAssertTrue(offline.isStale)
    }

    func testErrors() async {
        for (status, expected) in [(429, DataError.rateLimited("X")), (401, .unauthorized("X")), (500, .server("X", 500))] {
            do {
                _ = try await client(StubTransport([("x", status)])).get("https://example.com", ttl: 0)
                XCTFail("應拋出錯誤")
            } catch { XCTAssertEqual(error as? DataError, expected) }
        }
    }

    func testDiskCacheSurvivesNewInstance() async {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        await ResponseCache(directory: dir).set("k", Data("v".utf8))
        let hit = await ResponseCache(directory: dir).get("k")
        XCTAssertEqual(hit?.data, Data("v".utf8))
    }

    func testRateLimiterWindow() async {
        let limiter = RateLimiter(limit: 1, window: 10)
        let now = Date()
        let a = await limiter.acquire(now: now)
        let b = await limiter.acquire(now: now.addingTimeInterval(1))
        let c = await limiter.acquire(now: now.addingTimeInterval(11))
        XCTAssertEqual([a, b, c], [true, false, true])
    }

    func testKeyStaysInHeader() async throws {
        let stub = StubTransport([(#"{"c":10,"d":1,"o":9,"h":11,"l":9,"pc":9,"t":1767600000}"#, 200)])
        let service = MarketDataService(keys: ProviderKeys(finnhub: "SECRET"), transport: stub, cache: ResponseCache())
        _ = try await service.quote(StockID(market: .us, code: "aapl"))
        XCTAssertFalse(stub.requests[0].url!.absoluteString.contains("SECRET"))
        XCTAssertEqual(stub.requests[0].value(forHTTPHeaderField: "X-Finnhub-Token"), "SECRET")
    }

    func testDemoIsLabelledAndOffline() async throws {
        let stub = StubTransport([])
        let service = MarketDataService(keys: ProviderKeys(), transport: stub, cache: ResponseCache())
        let quote = try await service.quote(DemoData.stocks[0].stock)
        XCTAssertEqual(quote.freshness, .demo)
        XCTAssertTrue(stub.requests.isEmpty)
        XCTAssertEqual(DemoData.candles(DemoData.stocks[0].stock).map(\.close), DemoData.candles(DemoData.stocks[0].stock).map(\.close))
        XCTAssertTrue(DemoData.candles(DemoData.stocks[0].stock).allSatisfy(\.isValid))
    }

    func testNewerCandleReplacesLaggingExchangeQuote() {
        let info = StockInfo(stock: StockID(market: .twse, code: "2330"), name: "台積電")
        let day = { (n: Double) in Date(timeIntervalSince1970: 1_767_600_000 + n * 86400) }
        let candles = [1.0, 2].map { Candle(date: day($0), open: 10, high: 12, low: 9, close: 10 + $0, volume: 1) }
        let old = Quote(stock: info.stock, name: info.name, price: 11, asOf: day(1), source: "證交所", freshness: .endOfDay)
        let newer = MarketDataService.newerQuote(old, candles: candles, info: info)
        XCTAssertEqual(newer?.price, 12)
        XCTAssertEqual(newer?.change, 1)
        XCTAssertEqual(newer?.source, "FinMind")
        var same = old
        same.asOf = day(2)
        XCTAssertEqual(MarketDataService.newerQuote(same, candles: candles, info: info)?.source, "證交所")
    }

    func testAlerts() {
        let id = StockID(market: .twse, code: "2330")
        let quote = Quote(stock: id, name: "台積電", price: 110, change: 10, volume: 300, asOf: Date(), source: "t", freshness: .endOfDay)
        func run(_ kind: AlertKind, _ threshold: Double, average: Double? = 100) -> AlertTrigger? {
            AlertEvaluator.evaluate(AlertRule(stock: id, kind: kind, threshold: threshold), quote: quote,
                                    averageVolume: average, news: [], since: .distantPast)
        }
        XCTAssertNotNil(run(.priceAbove, 100))
        XCTAssertNil(run(.priceBelow, 100))
        XCTAssertNotNil(run(.riseAbove, 9))
        XCTAssertNil(run(.fallBelow, 1))
        XCTAssertNotNil(run(.volumeRatio, 3))
        XCTAssertNil(run(.volumeRatio, 3, average: nil))
        var demo = quote
        demo.freshness = .demo
        XCTAssertNil(AlertEvaluator.evaluate(AlertRule(stock: id, kind: .priceAbove, threshold: 1), quote: demo,
                                             averageVolume: nil, news: [], since: .distantPast))
    }

    func testReportDoesNotInventData() {
        let empty = StockDataset(info: StockInfo(stock: StockID(market: .us, code: "AAA"), name: "A"), issues: ["報價：無法連線"])
        let text = ReportEngine.report(.comprehensive, datasets: [empty])
        XCTAssertTrue(text.contains("無歷史行情"))
        XCTAssertTrue(text.contains("未取得財務資料"))
        XCTAssertTrue(text.contains("資料缺口：報價"))
        XCTAssertTrue(text.contains(ReportEngine.disclaimer))
    }

    func testClaudeRequestShape() throws {
        let request = try ClaudeClient(apiKey: "k").request(data: "d", task: "t")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-api-key"), "k")
        XCTAssertEqual(request.value(forHTTPHeaderField: "anthropic-version"), "2026-10-21")
        let body = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
        XCTAssertEqual(body["model"] as? String, "claude-opus-5-6")
        XCTAssertNil(body["temperature"])
    }
}
