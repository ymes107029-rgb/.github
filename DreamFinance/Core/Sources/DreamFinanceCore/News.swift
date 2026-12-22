import Foundation

public enum NewsCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    case taiwan, us, announcement, earnings, industry
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .taiwan: return "台灣"
        case .us: return "美國"
        case .announcement: return "重大訊息"
        case .earnings: return "財報"
        case .industry: return "產業"
        }
    }
}

public struct NewsItem: Codable, Hashable, Sendable, Identifiable {
    public var title: String
    public var summary: String?
    public var source: String
    public var url: URL?
    public var publishedAt: Date
    public var category: NewsCategory
    public var stock: StockID?
    public var id: String { "\(source)|\(title)|\(publishedAt.timeIntervalSince1970)" }
    public init(title: String, summary: String?, source: String, url: URL?, publishedAt: Date,
                category: NewsCategory, stock: StockID?) {
        self.title = title; self.summary = summary; self.source = source; self.url = url
        self.publishedAt = publishedAt; self.category = category; self.stock = stock
    }
}

public enum NewsClassifier {
    static let earnings = ["財報", "法說", "營收", "每股盈餘", "EPS", "earnings", "quarterly results", "guidance", "revenue"]
    static let industry = ["產業", "供應鏈", "類股", "industry", "sector", "supply chain"]
    /// 只做「需要留意」的關鍵字標記，不判斷利多利空。
    static let major = ["重大", "停牌", "停工", "火災", "併購", "收購", "下市", "減資", "增資", "裁員", "訴訟", "檢調", "掏空",
                        "bankruptcy", "merger", "acquisition", "lawsuit", "recall", "layoff", "investigation", "halt"]

    static func matches(_ title: String, _ words: [String]) -> Bool {
        let lower = title.lowercased()
        return words.contains { lower.contains($0.lowercased()) }
    }
    public static func category(_ title: String, default fallback: NewsCategory) -> NewsCategory {
        if matches(title, earnings) { return .earnings }
        if matches(title, industry) { return .industry }
        return fallback
    }
    public static func isMajor(_ item: NewsItem) -> Bool {
        item.category == .announcement || matches(item.title, major)
    }
    public static func dedupe(_ items: [NewsItem]) -> [NewsItem] {
        var seen = Set<String>()
        return items.sorted { $0.publishedAt > $1.publishedAt }.filter { seen.insert($0.title).inserted }
    }
}
