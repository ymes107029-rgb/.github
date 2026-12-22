import Foundation

public enum Market: String, Codable, CaseIterable, Sendable, Identifiable {
    case twse, tpex, us
    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .twse: return "上市"
        case .tpex: return "上櫃"
        case .us: return "美股"
        }
    }
    public var currency: String { self == .us ? "USD" : "TWD" }
    public var timeZone: TimeZone {
        TimeZone(identifier: self == .us ? "America/New_York" : "Asia/Taipei")!
    }
    public var isTaiwan: Bool { self != .us }
}

/// 股票識別碼。以「市場 + 代號」區分，避免不同市場代號重複。
public struct StockID: Hashable, Codable, Sendable, Identifiable {
    public let market: Market
    public let code: String
    public init(market: Market, code: String) {
        self.market = market
        self.code = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    }
    public var id: String { "\(market.rawValue):\(code)" }
    public init?(id: String) {
        let parts = id.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2, let market = Market(rawValue: parts[0]), !parts[1].isEmpty else { return nil }
        self.init(market: market, code: parts[1])
    }
}

public struct StockInfo: Hashable, Codable, Sendable, Identifiable {
    public let stock: StockID
    public let name: String
    public var id: String { stock.id }
    public init(stock: StockID, name: String) { self.stock = stock; self.name = name }
}

public enum Freshness: String, Codable, Sendable {
    case realtime, delayed, endOfDay, demo
    public var label: String {
        switch self {
        case .realtime: return "即時"
        case .delayed: return "延遲"
        case .endOfDay: return "收盤（歷史）"
        case .demo: return "展示資料・非真實行情"
        }
    }
}

public struct Quote: Codable, Hashable, Sendable {
    public var stock: StockID
    public var name: String
    public var price: Double
    public var change: Double?
    public var open: Double?
    public var high: Double?
    public var low: Double?
    public var previousClose: Double?
    public var volume: Double?
    public var asOf: Date
    public var source: String
    public var freshness: Freshness
    /// 連線失敗時改用快取的舊資料。
    public var isStale: Bool

    public init(stock: StockID, name: String, price: Double, change: Double? = nil, open: Double? = nil,
                high: Double? = nil, low: Double? = nil, previousClose: Double? = nil, volume: Double? = nil,
                asOf: Date, source: String, freshness: Freshness, isStale: Bool = false) {
        self.stock = stock; self.name = name; self.price = price; self.change = change
        self.open = open; self.high = high; self.low = low
        self.previousClose = previousClose ?? change.map { price - $0 }
        self.volume = volume; self.asOf = asOf; self.source = source
        self.freshness = freshness; self.isStale = isStale
    }

    public var changePercent: Double? {
        guard let change, let previousClose, previousClose != 0 else { return nil }
        return change / previousClose * 100
    }
}

public struct Candle: Codable, Hashable, Sendable, Identifiable {
    public let date: Date
    public let open, high, low, close, volume: Double
    public var id: Date { date }
    public init(date: Date, open: Double, high: Double, low: Double, close: Double, volume: Double) {
        self.date = date; self.open = open; self.high = high; self.low = low; self.close = close; self.volume = volume
    }
    public var isValid: Bool {
        open > 0 && close > 0 && low > 0 && high >= max(open, close) && low <= min(open, close) && volume >= 0
    }
}

public struct MarketIndex: Codable, Hashable, Sendable, Identifiable {
    public let name: String
    public let value: Double
    public let change: Double
    public let changePercent: Double
    public let asOf: Date
    public let source: String
    public var id: String { name }
    public init(name: String, value: Double, change: Double, changePercent: Double, asOf: Date, source: String) {
        self.name = name; self.value = value; self.change = change
        self.changePercent = changePercent; self.asOf = asOf; self.source = source
    }
}

public struct MarketBreadth: Codable, Hashable, Sendable {
    public let advancing, declining, unchanged: Int
    public let asOf: Date
    public init(advancing: Int, declining: Int, unchanged: Int, asOf: Date) {
        self.advancing = advancing; self.declining = declining; self.unchanged = unchanged; self.asOf = asOf
    }
}

public enum DataError: Error, Equatable, LocalizedError, Sendable {
    case missingKey(String)
    case rateLimited(String)
    case unauthorized(String)
    case server(String, Int)
    case network(String)
    case empty(String)
    case invalidData(String)
    case unsupported(String)

    public var errorDescription: String? {
        switch self {
        case .missingKey(let s): return "尚未設定 \(s) API 金鑰"
        case .rateLimited(let s): return "\(s) 已達呼叫上限，請稍後再試"
        case .unauthorized(let s): return "\(s) 拒絕存取（金鑰錯誤或方案不含此資料）"
        case .server(let s, let code): return "\(s) 伺服器錯誤（\(code)）"
        case .network(let s): return "無法連線到 \(s)"
        case .empty(let s): return "\(s) 沒有回傳資料"
        case .invalidData(let s): return "\(s) 回傳的資料格式錯誤"
        case .unsupported(let s): return "目前不支援：\(s)"
        }
    }
}
