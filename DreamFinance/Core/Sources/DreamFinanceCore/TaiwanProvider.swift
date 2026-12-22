import Foundation

/// 臺灣證券交易所與櫃買中心開放資料（免金鑰，盤後資料）。
public struct TaiwanProvider: Sendable {
    let api: APIClient
    static let twse = "https://openapi.twse.com.tw/v1"
    static let tpex = "https://www.tpex.org.tw/openapi/v1"
    public init(api: APIClient) { self.api = api }

    private func rows(_ url: String, ttl: TimeInterval = 900) async throws -> (rows: [[String: Any]], stale: Bool) {
        var headers = ["Accept": "application/json"]
        #if os(Linux)
        headers["Accept-Encoding"] = "identity" // 測試環境的代理下，櫃買中心的 gzip 傳輸會中斷
        #endif
        let fetched = try await api.get(url, headers: headers, ttl: ttl) {
            (try? JSONSerialization.jsonObject(with: $0)) is [Any]
        }
        let rows = try Parse.rows(try Parse.json(fetched.data, source: api.name), source: api.name)
        guard !rows.isEmpty else { throw DataError.empty(api.name) }
        return (rows, fetched.isStale)
    }

    public func allQuotes(_ market: Market) async throws -> [Quote] {
        switch market {
        case .twse:
            let r = try await rows("\(Self.twse)/exchangeReport/STOCK_DAY_ALL")
            return Self.parseTWSEQuotes(r.rows, stale: r.stale)
        case .tpex:
            let r = try await rows("\(Self.tpex)/tpex_mainboard_quotes")
            return Self.parseTPExQuotes(r.rows, stale: r.stale)
        case .us:
            throw DataError.unsupported("台股資料來源不提供美股")
        }
    }

    static func parseTWSEQuotes(_ rows: [[String: Any]], stale: Bool) -> [Quote] {
        rows.compactMap { row in
            guard let code = Parse.string(row["Code"]), let price = Parse.number(row["ClosingPrice"]), price > 0,
                  let date = Parse.rocDate(row["Date"]) else { return nil }
            return Quote(stock: StockID(market: .twse, code: code), name: Parse.string(row["Name"]) ?? code,
                         price: price, change: Parse.number(row["Change"]), open: Parse.number(row["OpeningPrice"]),
                         high: Parse.number(row["HighestPrice"]), low: Parse.number(row["LowestPrice"]),
                         volume: Parse.number(row["TradeVolume"]), asOf: date, source: "臺灣證券交易所",
                         freshness: .endOfDay, isStale: stale)
        }
    }

    static func parseTPExQuotes(_ rows: [[String: Any]], stale: Bool) -> [Quote] {
        rows.compactMap { row in
            guard let code = Parse.string(row["SecuritiesCompanyCode"]), let price = Parse.number(row["Close"]), price > 0,
                  let date = Parse.rocDate(row["Date"]) else { return nil }
            return Quote(stock: StockID(market: .tpex, code: code), name: Parse.string(row["CompanyName"]) ?? code,
                         price: price, change: Parse.number(row["Change"]), open: Parse.number(row["Open"]),
                         high: Parse.number(row["High"]), low: Parse.number(row["Low"]),
                         volume: Parse.number(row["TradingShares"]), asOf: date, source: "櫃買中心",
                         freshness: .endOfDay, isStale: stale)
        }
    }

    public func indices() async throws -> [MarketIndex] {
        let r = try await rows("\(Self.twse)/exchangeReport/MI_INDEX")
        return Self.parseIndices(r.rows)
    }

    static func parseIndices(_ rows: [[String: Any]]) -> [MarketIndex] {
        let wanted = ["發行量加權股價指數", "臺灣50指數", "電子類指數", "金融保險類指數"]
        return rows.compactMap { row in
            guard let name = Parse.string(row["指數"]), wanted.contains(name),
                  let value = Parse.number(row["收盤指數"]), let date = Parse.rocDate(row["日期"]) else { return nil }
            let sign: Double = Parse.string(row["漲跌"]) == "-" ? -1 : 1
            let points = abs(Parse.number(row["漲跌點數"]) ?? 0) * sign
            let percent = abs(Parse.number(row["漲跌百分比"]) ?? 0) * sign
            return MarketIndex(name: name, value: value, change: points, changePercent: percent,
                               asOf: date, source: "臺灣證券交易所")
        }
    }

    public static func breadth(_ quotes: [Quote]) -> MarketBreadth? {
        // 僅計四碼普通股，排除權證與 ETF
        let common = quotes.filter { $0.stock.code.count == 4 && !$0.stock.code.hasPrefix("00") }
        guard let date = common.map(\.asOf).max() else { return nil }
        let up = common.filter { ($0.change ?? 0) > 0 }.count
        let down = common.filter { ($0.change ?? 0) < 0 }.count
        return MarketBreadth(advancing: up, declining: down, unchanged: common.count - up - down, asOf: date)
    }

    public func valuation(_ stock: StockID) async throws -> Valuation {
        let twse = stock.market == .twse
        let r = try await rows(twse ? "\(Self.twse)/exchangeReport/BWIBBU_ALL" : "\(Self.tpex)/tpex_mainboard_peratio_analysis", ttl: 3600)
        let codeKey = twse ? "Code" : "SecuritiesCompanyCode"
        guard let row = r.rows.first(where: { Parse.string($0[codeKey]) == stock.code }) else { throw DataError.empty(api.name) }
        return Valuation(peRatio: Parse.number(row[twse ? "PEratio" : "PriceEarningRatio"]),
                         pbRatio: Parse.number(row[twse ? "PBratio" : "PriceBookRatio"]),
                         dividendYield: Parse.number(row[twse ? "DividendYield" : "YieldRatio"]),
                         asOf: Parse.rocDate(row["Date"]), source: twse ? "臺灣證券交易所" : "櫃買中心")
    }

    /// 重大訊息（公開資訊觀測站開放資料）。
    public func announcements(_ market: Market) async throws -> [NewsItem] {
        let url = market == .tpex ? "\(Self.tpex)/mopsfin_t187ap04_O" : "\(Self.twse)/opendata/t187ap04_L"
        let r = try await rows(url)
        return Self.parseAnnouncements(r.rows, market: market)
    }

    static func parseAnnouncements(_ rows: [[String: Any]], market: Market) -> [NewsItem] {
        rows.compactMap { row in
            guard let code = Parse.string(row["公司代號"] ?? row["SecuritiesCompanyCode"]),
                  let title = Parse.string(row["主旨"]),
                  let date = Parse.rocDate(row["發言日期"] ?? row["Date"]) else { return nil }
            let name = Parse.string(row["公司名稱"] ?? row["CompanyName"]) ?? code
            return NewsItem(title: "【\(name) \(code)】\(title)", summary: Parse.string(row["說明"]),
                            source: "公開資訊觀測站", url: URL(string: "https://mops.twse.com.tw/mops/#/web/t05sr01_1"),
                            publishedAt: date, category: .announcement, stock: StockID(market: market, code: code))
        }
    }
}
