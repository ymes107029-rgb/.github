import Foundation

/// Finnhub：美股報價、搜尋、新聞與財務指標（需免費金鑰）。
public struct FinnhubProvider: Sendable {
    let api: APIClient
    let key: String?
    static let base = "https://finnhub.io/api/v1"
    public init(api: APIClient, key: String?) { self.api = api; self.key = key }

    private func get(_ path: String, _ query: [(String, String)], ttl: TimeInterval) async throws -> (object: Any, stale: Bool) {
        guard let key, !key.isEmpty else { throw DataError.missingKey("Finnhub") }
        let fetched = try await api.get(Self.base + path, query: query, headers: ["X-Finnhub-Token": key], ttl: ttl) {
            (try? JSONSerialization.jsonObject(with: $0)) != nil
        }
        return (try Parse.json(fetched.data, source: api.name), fetched.isStale)
    }

    public func quote(_ stock: StockID, name: String) async throws -> Quote {
        let r = try await get("/quote", [("symbol", stock.code)], ttl: 30)
        return try Self.parseQuote(r.object, stock: stock, name: name, stale: r.stale)
    }

    static func parseQuote(_ object: Any, stock: StockID, name: String, stale: Bool) throws -> Quote {
        guard let o = object as? [String: Any] else { throw DataError.invalidData("Finnhub") }
        // 查無代號時 Finnhub 回傳全 0
        guard let price = Parse.number(o["c"]), price > 0, let t = Parse.number(o["t"]), t > 0 else {
            throw DataError.empty("Finnhub")
        }
        return Quote(stock: stock, name: name, price: price, change: Parse.number(o["d"]), open: Parse.number(o["o"]),
                     high: Parse.number(o["h"]), low: Parse.number(o["l"]), previousClose: Parse.number(o["pc"]),
                     asOf: Date(timeIntervalSince1970: t), source: "Finnhub", freshness: .realtime, isStale: stale)
    }

    public func search(_ text: String) async throws -> [StockInfo] {
        let r = try await get("/search", [("q", text), ("exchange", "US")], ttl: 3600)
        let list = (r.object as? [String: Any])?["result"] as? [[String: Any]] ?? []
        return list.compactMap { row in
            guard let symbol = Parse.string(row["symbol"]) else { return nil }
            return StockInfo(stock: StockID(market: .us, code: symbol), name: Parse.string(row["description"]) ?? symbol)
        }
    }

    public func companyNews(_ stock: StockID, from: Date, to: Date) async throws -> [NewsItem] {
        let zone = Market.us.timeZone
        let r = try await get("/company-news", [
            ("symbol", stock.code), ("from", Parse.dayString(from, timeZone: zone)), ("to", Parse.dayString(to, timeZone: zone)),
        ], ttl: 900)
        return Self.parseNews(r.object, stock: stock)
    }

    public func marketNews() async throws -> [NewsItem] {
        let r = try await get("/news", [("category", "general")], ttl: 900)
        return Self.parseNews(r.object, stock: nil)
    }

    static func parseNews(_ object: Any, stock: StockID?) -> [NewsItem] {
        (object as? [[String: Any]] ?? []).compactMap { row in
            guard let title = Parse.string(row["headline"]), let t = Parse.number(row["datetime"]), t > 0 else { return nil }
            return NewsItem(title: title, summary: Parse.string(row["summary"]), source: Parse.string(row["source"]) ?? "Finnhub",
                            url: Parse.string(row["url"]).flatMap(URL.init(string:)),
                            publishedAt: Date(timeIntervalSince1970: t),
                            category: NewsClassifier.category(title, default: .us), stock: stock)
        }
    }

    public func valuation(_ stock: StockID) async throws -> Valuation {
        let r = try await get("/stock/metric", [("symbol", stock.code), ("metric", "all")], ttl: 3600)
        guard let m = (r.object as? [String: Any])?["metric"] as? [String: Any], !m.isEmpty else {
            throw DataError.empty("Finnhub")
        }
        return Valuation(peRatio: Parse.number(m["peTTM"]), pbRatio: Parse.number(m["pbQuarterly"]),
                         dividendYield: Parse.number(m["dividendYieldIndicatedAnnual"]), asOf: nil, source: "Finnhub")
    }

    public func financials(_ stock: StockID) async throws -> [FinancialPeriod] {
        let r = try await get("/stock/financials-reported", [("symbol", stock.code), ("freq", "quarterly")], ttl: 86400)
        let periods = Self.parseFinancials(r.object)
        guard !periods.isEmpty else { throw DataError.empty("Finnhub") }
        return periods
    }

    static func parseFinancials(_ object: Any) -> [FinancialPeriod] {
        let data = (object as? [String: Any])?["data"] as? [[String: Any]] ?? []
        return data.prefix(8).compactMap { filing -> FinancialPeriod? in
            guard let end = Parse.string(filing["endDate"]), let report = filing["report"] as? [String: Any] else { return nil }
            var values: [String: Double] = [:]
            for section in ["ic", "bs", "cf"] {
                for item in report[section] as? [[String: Any]] ?? [] {
                    guard var concept = Parse.string(item["concept"]), let value = Parse.number(item["value"]) else { continue }
                    if let cut = concept.firstIndex(where: { $0 == "_" || $0 == ":" }) {
                        concept = String(concept[concept.index(after: cut)...])
                    }
                    if values[concept] == nil { values[concept] = value }
                }
            }
            func first(_ keys: String...) -> Double? { keys.compactMap { values[$0] }.first }
            return FinancialPeriod(
                period: String(end.prefix(10)),
                revenue: first("RevenueFromContractWithCustomerExcludingAssessedTax", "Revenues", "SalesRevenueNet"),
                grossProfit: first("GrossProfit"),
                operatingIncome: first("OperatingIncomeLoss"),
                netIncome: first("NetIncomeLoss"),
                eps: first("EarningsPerShareDiluted", "EarningsPerShareBasic"),
                totalAssets: first("Assets"),
                totalLiabilities: first("Liabilities"),
                equity: first("StockholdersEquity"),
                operatingCashFlow: first("NetCashProvidedByUsedInOperatingActivities"),
                investingCashFlow: first("NetCashProvidedByUsedInInvestingActivities"),
                financingCashFlow: first("NetCashProvidedByUsedInFinancingActivities"),
                cashFlowIsCumulative: true)
        }.sorted { $0.period < $1.period }
    }
}
