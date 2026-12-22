import Foundation

public struct ProviderKeys: Sendable {
    public var finnhub: String?
    public var finmind: String?
    public init(finnhub: String? = nil, finmind: String? = nil) { self.finnhub = finnhub; self.finmind = finmind }
}

/// App 唯一的資料入口：依市場選擇來源。
public struct MarketDataService: Sendable {
    public let taiwan: TaiwanProvider
    public let finmind: FinMindProvider
    public let finnhub: FinnhubProvider

    public init(keys: ProviderKeys, transport: HTTPTransport = URLSessionTransport(), cache: ResponseCache,
                limiters: Limiters = Limiters()) {
        func client(_ name: String, _ limiter: RateLimiter) -> APIClient {
            APIClient(name: name, transport: transport, cache: cache, limiter: limiter)
        }
        taiwan = TaiwanProvider(api: client("證交所／櫃買中心", limiters.taiwan))
        finmind = FinMindProvider(api: client("FinMind", limiters.finmind), token: keys.finmind)
        finnhub = FinnhubProvider(api: client("Finnhub", limiters.finnhub), key: keys.finnhub)
    }

    /// 限流器需跨服務實例共用。
    public struct Limiters: Sendable {
        let taiwan = RateLimiter(limit: 30, window: 60)
        let finmind = RateLimiter(limit: 280, window: 3600)
        let finnhub = RateLimiter(limit: 55, window: 60)
        public init() {}
    }

    public func quote(_ stock: StockID, name: String = "") async throws -> Quote {
        if DemoData.isDemo(stock) { return DemoData.quote(stock) }
        if stock.market.isTaiwan {
            guard let q = try await taiwan.allQuotes(stock.market).first(where: { $0.stock == stock }) else {
                throw DataError.empty("證交所／櫃買中心")
            }
            return q
        }
        let displayName = name.isEmpty ? stock.code : name
        do { return try await finnhub.quote(stock, name: displayName) }
        catch DataError.missingKey(let provider) {
            // 沒有 Finnhub 金鑰時退回 FinMind 日線，明確標示為收盤資料
            guard let candles = try? await history(stock, days: 14), candles.count >= 2 else {
                throw DataError.missingKey(provider)
            }
            let last = candles[candles.count - 1], previous = candles[candles.count - 2]
            return Quote(stock: stock, name: displayName, price: last.close, change: last.close - previous.close,
                         open: last.open, high: last.high, low: last.low, volume: last.volume,
                         asOf: last.date, source: "FinMind", freshness: .endOfDay)
        }
    }

    public func history(_ stock: StockID, days: Int) async throws -> [Candle] {
        if DemoData.isDemo(stock) { return DemoData.candles(stock) }
        // 以日為單位固定起始日，讓快取能命中
        let calendar = Parse.calendar(stock.market.timeZone)
        let start = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: Date()))!
        return try await finmind.history(stock, from: start)
    }

    public func search(_ text: String) async throws -> [StockInfo] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return [] }
        var results: [StockInfo] = []
        var failure: Error?
        for market in [Market.twse, .tpex] {
            do {
                results += try await taiwan.allQuotes(market)
                    .filter { $0.stock.code.hasPrefix(query.uppercased()) || $0.name.localizedCaseInsensitiveContains(query) }
                    .prefix(20).map { StockInfo(stock: $0.stock, name: $0.name) }
            } catch { failure = error }
        }
        if query.allSatisfy({ $0.isASCII }) {
            do { results += try await finnhub.search(query).prefix(15) }
            catch DataError.missingKey {
                // 沒有金鑰時仍允許以代號直接加入美股
                if query.allSatisfy({ $0.isLetter || $0 == "." }) && query.count <= 5 {
                    results.append(StockInfo(stock: StockID(market: .us, code: query), name: query.uppercased()))
                }
            } catch { failure = error }
        }
        if results.isEmpty, let failure { throw failure }
        return results
    }

    public func valuation(_ stock: StockID) async throws -> Valuation {
        stock.market.isTaiwan ? try await taiwan.valuation(stock) : try await finnhub.valuation(stock)
    }

    public func financials(_ stock: StockID) async throws -> [FinancialPeriod] {
        if stock.market.isTaiwan {
            let start = Parse.calendar(stock.market.timeZone).date(byAdding: .year, value: -3, to: Date())!
            let year = Parse.calendar(stock.market.timeZone).component(.year, from: start)
            let fixed = Parse.isoDate("\(year)-01-01", timeZone: stock.market.timeZone)!
            return try await finmind.financials(stock, from: fixed)
        }
        return try await finnhub.financials(stock)
    }

    public func news(_ stock: StockID, now: Date = Date()) async throws -> [NewsItem] {
        if DemoData.isDemo(stock) { return [] }
        let calendar = Parse.calendar(stock.market.timeZone)
        if stock.market == .us {
            let from = calendar.date(byAdding: .day, value: -7, to: now)!
            return NewsClassifier.dedupe(try await finnhub.companyNews(stock, from: from, to: now))
        }
        var items: [NewsItem] = []
        var failure: Error?
        for offset in 0..<3 {
            let day = calendar.date(byAdding: .day, value: -offset, to: now)!
            do { items += try await finmind.news(stock, day: day) }
            catch DataError.empty { continue }
            catch { failure = error; break }
        }
        do { items += try await taiwan.announcements(stock.market).filter { $0.stock == stock } }
        catch { failure = failure ?? error }
        if items.isEmpty, let failure { throw failure }
        return NewsClassifier.dedupe(items)
    }

    public func usIndices() async throws -> [MarketIndex] {
        var out: [MarketIndex] = []
        var failure: Error?
        for (code, name) in [("^GSPC", "S&P 500"), ("^DJI", "道瓊工業"), ("^IXIC", "那斯達克")] {
            do {
                let c = try await history(StockID(market: .us, code: code), days: 14)
                guard c.count >= 2 else { continue }
                let last = c[c.count - 1].close, previous = c[c.count - 2].close
                out.append(MarketIndex(name: name, value: last, change: last - previous,
                                       changePercent: (last / previous - 1) * 100,
                                       asOf: c[c.count - 1].date, source: "FinMind"))
            } catch { failure = error }
        }
        if out.isEmpty, let failure { throw failure }
        return out
    }
}
