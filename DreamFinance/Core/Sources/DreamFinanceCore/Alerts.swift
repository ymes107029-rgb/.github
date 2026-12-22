import Foundation

public enum AlertKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case priceAbove, priceBelow, riseAbove, fallBelow, volumeRatio, majorNews
    public var id: String { rawValue }
    public var label: String {
        switch self {
        case .priceAbove: return "價格高於"
        case .priceBelow: return "價格低於"
        case .riseAbove: return "漲幅超過 %"
        case .fallBelow: return "跌幅超過 %"
        case .volumeRatio: return "成交量超過 20 日均量（倍）"
        case .majorNews: return "重大新聞"
        }
    }
    public var needsThreshold: Bool { self != .majorNews }
}

public struct AlertRule: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var stock: StockID
    public var kind: AlertKind
    public var threshold: Double
    public init(id: UUID = UUID(), stock: StockID, kind: AlertKind, threshold: Double) {
        self.id = id; self.stock = stock; self.kind = kind; self.threshold = threshold
    }
}

public struct AlertTrigger: Hashable, Sendable {
    public let ruleID: UUID
    public let title: String
    public let body: String
    /// 相同鍵值只通知一次。
    public let dedupeKey: String
}

public enum AlertEvaluator {
    /// 展示資料一律不觸發提醒。
    public static func evaluate(_ rule: AlertRule, quote: Quote?, averageVolume: Double?,
                                news: [NewsItem], since: Date) -> AlertTrigger? {
        if rule.kind == .majorNews {
            guard let item = news.first(where: { $0.stock == rule.stock && $0.publishedAt > since && NewsClassifier.isMajor($0) })
            else { return nil }
            return AlertTrigger(ruleID: rule.id, title: "\(rule.stock.code) 重大消息", body: item.title,
                                dedupeKey: "\(rule.id)|\(item.id)")
        }
        guard let quote, quote.stock == rule.stock, quote.freshness != .demo else { return nil }
        let message: String?
        switch rule.kind {
        case .priceAbove: message = quote.price >= rule.threshold ? "價格 \(fmt(quote.price)) ≥ \(fmt(rule.threshold))" : nil
        case .priceBelow: message = quote.price <= rule.threshold ? "價格 \(fmt(quote.price)) ≤ \(fmt(rule.threshold))" : nil
        case .riseAbove:
            message = quote.changePercent.flatMap { $0 >= abs(rule.threshold) ? "上漲 \(fmt($0))%" : nil }
        case .fallBelow:
            message = quote.changePercent.flatMap { $0 <= -abs(rule.threshold) ? "下跌 \(fmt(-$0))%" : nil }
        case .volumeRatio:
            if let volume = quote.volume, let averageVolume, averageVolume > 0, volume / averageVolume >= rule.threshold {
                message = "成交量為 20 日均量的 \(fmt(volume / averageVolume)) 倍"
            } else { message = nil }
        case .majorNews: message = nil
        }
        guard let message else { return nil }
        return AlertTrigger(ruleID: rule.id, title: "\(quote.name)（\(rule.stock.code)）",
                            body: "\(message)・\(quote.freshness.label) \(quote.asOf.dayString(in: rule.stock.market))",
                            dedupeKey: "\(rule.id)|\(quote.asOf.dayString(in: rule.stock.market))")
    }

    static func fmt(_ v: Double) -> String { String(format: "%.2f", v) }
}
