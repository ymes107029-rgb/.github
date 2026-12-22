import Foundation

/// FinMind：台股歷史股價、財報、新聞，以及美股日線（金鑰選填，未登入額度較低）。
public struct FinMindProvider: Sendable {
    let api: APIClient
    let token: String?
    static let base = "https://api.finmindtrade.com/api/v4/data"
    public init(api: APIClient, token: String?) { self.api = api; self.token = token }

    private func data(_ dataset: String, id: String, start: Date, ttl: TimeInterval) async throws -> (rows: [[String: Any]], stale: Bool) {
        var headers: [String: String] = [:]
        if let token, !token.isEmpty { headers["Authorization"] = "Bearer \(token)" }
        let fetched = try await api.get(Self.base, query: [
            ("dataset", dataset), ("data_id", id), ("start_date", Parse.dayString(start, timeZone: Market.twse.timeZone)),
        ], headers: headers, ttl: ttl) {
            ((try? JSONSerialization.jsonObject(with: $0)) as? [String: Any])?["data"] is [Any]
        }
        guard let object = try Parse.json(fetched.data, source: api.name) as? [String: Any],
              let list = object["data"] else { throw DataError.invalidData(api.name) }
        let rows = try Parse.rows(list, source: api.name)
        guard !rows.isEmpty else { throw DataError.empty(api.name) }
        return (rows, fetched.isStale)
    }

    public func history(_ stock: StockID, from start: Date) async throws -> [Candle] {
        let us = stock.market == .us
        let r = try await data(us ? "USStockPrice" : "TaiwanStockPrice", id: stock.code, start: start, ttl: 1800)
        return Self.parseCandles(r.rows, market: stock.market)
    }

    static func parseCandles(_ rows: [[String: Any]], market: Market) -> [Candle] {
        let us = market == .us
        return rows.compactMap { row -> Candle? in
            guard let date = Parse.isoDate(row["date"], timeZone: market.timeZone),
                  let open = Parse.number(row[us ? "Open" : "open"]),
                  let high = Parse.number(row[us ? "High" : "max"]),
                  let low = Parse.number(row[us ? "Low" : "min"]),
                  let close = Parse.number(row[us ? "Close" : "close"]) else { return nil }
            let candle = Candle(date: date, open: open, high: high, low: low, close: close,
                                volume: Parse.number(row[us ? "Volume" : "Trading_Volume"]) ?? 0)
            return candle.isValid ? candle : nil
        }.sorted { $0.date < $1.date }
    }

    public func financials(_ stock: StockID, from start: Date) async throws -> [FinancialPeriod] {
        guard stock.market.isTaiwan else { throw DataError.unsupported("美股財報請使用 Finnhub") }
        let income = try await data("TaiwanStockFinancialStatements", id: stock.code, start: start, ttl: 86400)
        // 資產負債表與現金流量表取不到時，保留損益表結果
        let balance = (try? await data("TaiwanStockBalanceSheet", id: stock.code, start: start, ttl: 86400))?.rows ?? []
        let cash = (try? await data("TaiwanStockCashFlowsStatement", id: stock.code, start: start, ttl: 86400))?.rows ?? []
        return Self.parseFinancials(income: income.rows, balance: balance, cash: cash)
    }

    static func parseFinancials(income: [[String: Any]], balance: [[String: Any]], cash: [[String: Any]]) -> [FinancialPeriod] {
        var table: [String: [String: Double]] = [:]
        for row in income + balance + cash {
            guard let date = Parse.string(row["date"]), let type = Parse.string(row["type"]),
                  let value = Parse.number(row["value"]) else { continue }
            table[date, default: [:]][type] = value
        }
        let incomeDates = Set(income.compactMap { Parse.string($0["date"]) })
        return incomeDates.sorted().map { date in
            let v = table[date] ?? [:]
            func first(_ keys: String...) -> Double? { keys.compactMap { v[$0] }.first }
            return FinancialPeriod(
                period: date,
                revenue: first("Revenue"),
                grossProfit: first("GrossProfit"),
                operatingIncome: first("OperatingIncome"),
                netIncome: first("IncomeAfterTaxes", "IncomeFromContinuingOperations"),
                eps: first("EPS"),
                totalAssets: first("TotalAssets"),
                totalLiabilities: first("Liabilities"),
                equity: first("Equity"),
                operatingCashFlow: first("CashFlowsFromOperatingActivities", "NetCashInflowFromOperatingActivities"),
                investingCashFlow: first("CashProvidedByInvestingActivities"),
                financingCashFlow: first("CashFlowsProvidedFromFinancingActivities"),
                cashFlowIsCumulative: true)
        }
    }

    /// FinMind 新聞資料集一次只回傳起始日當天資料。
    public func news(_ stock: StockID, day: Date) async throws -> [NewsItem] {
        let r = try await data("TaiwanStockNews", id: stock.code, start: day, ttl: 1800)
        return Self.parseNews(r.rows, stock: stock)
    }

    static func parseNews(_ rows: [[String: Any]], stock: StockID) -> [NewsItem] {
        rows.compactMap { row in
            guard let title = Parse.string(row["title"]),
                  let date = Parse.isoDate(row["date"], timeZone: stock.market.timeZone) else { return nil }
            return NewsItem(title: title, summary: Parse.string(row["description"]),
                            source: Parse.string(row["source"]) ?? "FinMind",
                            url: Parse.string(row["link"]).flatMap(URL.init(string:)),
                            publishedAt: date, category: NewsClassifier.category(title, default: .taiwan), stock: stock)
        }
    }
}
