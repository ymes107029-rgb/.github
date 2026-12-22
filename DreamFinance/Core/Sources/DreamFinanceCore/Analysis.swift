import Foundation

/// 分析所需的實際資料。缺少的部分留空，報告會如實寫「無資料」。
public struct StockDataset: Sendable {
    public var info: StockInfo
    public var quote: Quote?
    public var candles: [Candle]
    public var valuation: Valuation?
    public var financials: [FinancialPeriod]
    public var news: [NewsItem]
    public var issues: [String]
    public init(info: StockInfo, quote: Quote? = nil, candles: [Candle] = [], valuation: Valuation? = nil,
                financials: [FinancialPeriod] = [], news: [NewsItem] = [], issues: [String] = []) {
        self.info = info; self.quote = quote; self.candles = candles; self.valuation = valuation
        self.financials = financials; self.news = news; self.issues = issues
    }
}

public extension MarketDataService {
    /// 交易所開放資料有時比歷史日線晚一天更新；收盤資料以日期較新者為準。
    static func newerQuote(_ quote: Quote?, candles: [Candle], info: StockInfo) -> Quote? {
        guard let quote, quote.freshness == .endOfDay, info.stock.market.isTaiwan, candles.count >= 2,
              let last = candles.last,
              last.date.dayString(in: info.stock.market) > quote.asOf.dayString(in: info.stock.market) else { return quote }
        return Quote(stock: info.stock, name: info.name, price: last.close, change: last.close - candles[candles.count - 2].close,
                     open: last.open, high: last.high, low: last.low, volume: last.volume, asOf: last.date,
                     source: "FinMind", freshness: .endOfDay)
    }

    func dataset(_ info: StockInfo, days: Int = 400) async -> StockDataset {
        var set = StockDataset(info: info)
        do { set.quote = try await quote(info.stock, name: info.name) } catch { set.issues.append("報價：\(error.localizedDescription)") }
        do { set.candles = try await history(info.stock, days: days) } catch { set.issues.append("歷史行情：\(error.localizedDescription)") }
        set.quote = Self.newerQuote(set.quote, candles: set.candles, info: info)
        if !DemoData.isDemo(info.stock) {
            do { set.valuation = try await valuation(info.stock) } catch { set.issues.append("估值：\(error.localizedDescription)") }
            do { set.financials = try await financials(info.stock) } catch { set.issues.append("財報：\(error.localizedDescription)") }
            do { set.news = try await news(info.stock) } catch { set.issues.append("新聞：\(error.localizedDescription)") }
        }
        return set
    }
}

public enum ReportKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case comprehensive, trend, technical, fundamental, news, risk, compare, daily, weekly, monthly
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .comprehensive: return "綜合觀察"
        case .trend: return "趨勢分析"
        case .technical: return "技術分析"
        case .fundamental: return "基本面分析"
        case .news: return "新聞分析"
        case .risk: return "風險分析"
        case .compare: return "多股比較"
        case .daily: return "每日報告"
        case .weekly: return "每週報告"
        case .monthly: return "每月報告"
        }
    }
    public var lookbackDays: Int {
        switch self {
        case .daily: return 1
        case .weekly: return 5
        default: return 20
        }
    }
}

/// 規則式分析：只陳述由資料計算出的事實，不需要任何 AI 金鑰。
public enum ReportEngine {
    public static let disclaimer = "本報告僅整理已取得的歷史資料，資料可能延遲、缺漏或有誤；不構成投資建議，也無法預測未來漲跌。"

    public static func report(_ kind: ReportKind, datasets: [StockDataset], generatedAt: Date = Date()) -> String {
        var lines = ["# \(kind.label)", "產生時間：\(Parse.dayString(generatedAt, timeZone: Market.twse.timeZone))（台北）", ""]
        if datasets.isEmpty { lines.append("沒有可分析的股票。") }
        if kind == .compare { lines += comparison(datasets) }
        for set in datasets {
            lines.append("## \(set.info.name)（\(set.info.stock.code)・\(set.info.stock.market.displayName)）")
            if DemoData.isDemo(set.info.stock) { lines.append("**展示資料：公司與數字皆為虛構。**") }
            let sections: [(String, [String])]
            switch kind {
            case .trend: sections = [("市場趨勢", trend(set, kind: kind))]
            case .technical: sections = [("技術指標", technical(set))]
            case .fundamental: sections = [("基本面", fundamental(set))]
            case .news: sections = [("新聞事件", news(set))]
            case .risk: sections = [("風險因素", risk(set))]
            case .compare: sections = [("風險因素", risk(set))]
            default:
                sections = [("市場趨勢", trend(set, kind: kind)), ("技術指標", technical(set)), ("基本面", fundamental(set)),
                            ("新聞事件", news(set)), ("風險因素", risk(set)), ("後續觀察重點", watchPoints(set))]
            }
            for (title, body) in sections {
                lines.append("### \(title)")
                lines += body.map { "- \($0)" }
            }
            lines.append("### 資料日期與來源")
            lines += sources(set).map { "- \($0)" }
            lines.append("")
        }
        lines.append("---")
        lines.append(disclaimer)
        return lines.joined(separator: "\n")
    }

    static func f(_ v: Double?, _ suffix: String = "") -> String {
        guard let v else { return "無資料" }
        return String(format: "%.2f", v) + suffix
    }

    static func last(_ series: [Double?]) -> Double? { series.last ?? nil }

    static func trend(_ set: StockDataset, kind: ReportKind) -> [String] {
        let closes = set.candles.map(\.close)
        guard let close = closes.last else { return ["無歷史行情，無法判讀趨勢。"] }
        var out = ["最新收盤 \(f(close))；近 \(kind.lookbackDays) 個交易日變動 \(f(Indicators.returnPercent(closes, days: kind.lookbackDays), "%"))。"]
        if let ma20 = last(Indicators.sma(closes, period: 20)), let ma60 = last(Indicators.sma(closes, period: 60)) {
            let position: String
            if close > ma20 && ma20 > ma60 { position = "收盤高於 MA20 且 MA20 高於 MA60（均線偏多排列）" }
            else if close < ma20 && ma20 < ma60 { position = "收盤低於 MA20 且 MA20 低於 MA60（均線偏空排列）" }
            else { position = "價格與均線交錯，方向不明確" }
            out.append(position + "。均線是落後指標，不代表之後走勢。")
        } else {
            out.append("歷史資料不足 60 日，無法判斷均線排列。")
        }
        return out
    }

    static func technical(_ set: StockDataset) -> [String] {
        let closes = set.candles.map(\.close)
        guard !closes.isEmpty else { return ["無歷史行情，無法計算指標。"] }
        let ma = [5, 10, 20, 60].map { "MA\($0) \(f(last(Indicators.sma(closes, period: $0))))" }.joined(separator: "、")
        let rsi = last(Indicators.rsi(closes))
        let macd = Indicators.macd(closes)
        let kd = Indicators.kd(set.candles)
        var out = [ma]
        var rsiNote = ""
        if let rsi { rsiNote = rsi >= 70 ? "（高於 70，常稱超買區）" : rsi <= 30 ? "（低於 30，常稱超賣區）" : "（中性區）" }
        out.append("RSI(14) \(f(rsi))\(rsiNote)")
        out.append("MACD：DIF \(f(last(macd.dif)))、訊號線 \(f(last(macd.signal)))、柱狀 \(f(last(macd.histogram)))")
        out.append("KD(9)：K \(f(last(kd.k)))、D \(f(last(kd.d)))")
        return out
    }

    static func fundamental(_ set: StockDataset) -> [String] {
        var out: [String] = []
        if let v = set.valuation {
            out.append("本益比 \(f(v.peRatio))、股價淨值比 \(f(v.pbRatio))、殖利率 \(f(v.dividendYield, "%"))")
        }
        if let p = set.financials.last {
            out.append("最近一期（\(p.period)）：營收 \(amount(p.revenue, set))、EPS \(f(p.eps))")
            out.append("毛利率 \(f(p.grossMargin, "%"))、營業利益率 \(f(p.operatingMargin, "%"))、單季 ROE \(f(p.quarterlyROE, "%"))、負債比率 \(f(p.debtRatio, "%"))")
            out.append("營業現金流\(p.cashFlowIsCumulative ? "（年初至今累計）" : "") \(amount(p.operatingCashFlow, set))")
            if set.financials.count >= 5, let now = p.revenue, let before = set.financials[set.financials.count - 5].revenue, before != 0 {
                out.append("營收較四季前變動 \(f((now / before - 1) * 100, "%"))")
            }
        }
        return out.isEmpty ? ["未取得財務資料。"] : out
    }

    static func amount(_ v: Double?, _ set: StockDataset) -> String {
        guard let v else { return "無資料" }
        return String(format: "%.2f 億 %@", v / 1e8, set.info.stock.market.currency)
    }

    static func news(_ set: StockDataset) -> [String] {
        guard !set.news.isEmpty else { return ["未取得近期新聞（不代表沒有事件）。"] }
        return set.news.prefix(8).map {
            "\(Parse.dayString($0.publishedAt, timeZone: set.info.stock.market.timeZone))〔\($0.source)〕\($0.title)\(NewsClassifier.isMajor($0) ? "（需留意）" : "")"
        }
    }

    static func risk(_ set: StockDataset) -> [String] {
        var out: [String] = []
        let closes = set.candles.map(\.close)
        if let v = Indicators.annualizedVolatility(closes) { out.append("近 60 日年化波動率 \(f(v, "%"))") }
        if let d = Indicators.maxDrawdown(Array(closes.suffix(250))) { out.append("近一年內最大回撤 \(f(d, "%"))") }
        if let debt = set.financials.last?.debtRatio, debt > 70 { out.append("負債比率 \(f(debt, "%")) 偏高（金融業性質不同，需分開看待）") }
        if let eps = set.financials.last?.eps, eps < 0 { out.append("最近一期 EPS 為負") }
        if let pe = set.valuation?.peRatio, pe > 40 { out.append("本益比 \(f(pe)) 偏高") }
        if set.quote?.isStale == true { out.append("報價為連線失敗時的快取舊資料") }
        out += set.issues.map { "資料缺口：\($0)" }
        return out.isEmpty ? ["依現有資料未標記特定風險；不代表沒有風險。"] : out
    }

    static func watchPoints(_ set: StockDataset) -> [String] {
        var out: [String] = []
        let recent = set.candles.suffix(20)
        if let high = recent.map(\.high).max(), let low = recent.map(\.low).min() {
            out.append("近 20 日高點 \(f(high))、低點 \(f(low))，留意價格是否突破或跌破")
        }
        if let ma20 = last(Indicators.sma(set.candles.map(\.close), period: 20)) { out.append("與 MA20（\(f(ma20))）的相對位置") }
        out.append("下一期營收與財報公告")
        if set.news.contains(where: NewsClassifier.isMajor) { out.append("上述標記消息的後續公告") }
        return out
    }

    static func comparison(_ sets: [StockDataset]) -> [String] {
        var out = ["## 比較表", "| 股票 | 20日變動 | RSI | 本益比 | 毛利率 | 年化波動 |", "|---|---|---|---|---|---|"]
        for s in sets {
            let closes = s.candles.map(\.close)
            out.append("| \(s.info.stock.code) | \(f(Indicators.returnPercent(closes, days: 20), "%")) | \(f(last(Indicators.rsi(closes)))) | \(f(s.valuation?.peRatio)) | \(f(s.financials.last?.grossMargin, "%")) | \(f(Indicators.annualizedVolatility(closes), "%")) |")
        }
        out.append("")
        out.append("不同市場與產業的指標不宜直接比較。")
        out.append("")
        return out
    }

    static func sources(_ set: StockDataset) -> [String] {
        var out: [String] = []
        let zone = set.info.stock.market.timeZone
        if let q = set.quote {
            out.append("報價：\(q.source)，\(q.freshness.label)，\(Parse.dayString(q.asOf, timeZone: zone))\(q.isStale ? "（快取）" : "")")
        }
        if let first = set.candles.first, let end = set.candles.last {
            out.append("歷史行情：\(DemoData.isDemo(set.info.stock) ? "展示資料" : "FinMind")，\(Parse.dayString(first.date, timeZone: zone))～\(Parse.dayString(end.date, timeZone: zone))")
        }
        if let v = set.valuation { out.append("估值：\(v.source)\(v.asOf.map { "，" + Parse.dayString($0, timeZone: zone) } ?? "")") }
        if let p = set.financials.last { out.append("財報：\(set.info.stock.market.isTaiwan ? "FinMind" : "Finnhub")，期末日 \(p.period)") }
        return out.isEmpty ? ["沒有取得任何資料。"] : out
    }
}
