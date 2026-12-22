import Foundation
import SwiftData
import DreamFinanceCore

@Model
final class Watchlist {
    var name: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \WatchItem.list) var items: [WatchItem] = []
    init(name: String, createdAt: Date = .now) { self.name = name; self.createdAt = createdAt }

    var sortedItems: [WatchItem] { items.sorted { $0.addedAt < $1.addedAt } }

    static func seedIfNeeded(_ context: ModelContext) {
        if ((try? context.fetchCount(FetchDescriptor<Watchlist>())) ?? 0) == 0 {
            context.insert(Watchlist(name: "我的自選股"))
            try? context.save()
        }
    }
}

@Model
final class WatchItem {
    var stockID: String
    var name: String
    var category: String
    var addedAt: Date
    var list: Watchlist?
    init(info: StockInfo, category: String = "") {
        stockID = info.stock.id; name = info.name; self.category = category; addedAt = .now
    }
    var info: StockInfo? { StockID(id: stockID).map { StockInfo(stock: $0, name: name) } }
}

@Model
final class AlertModel {
    var ruleID: UUID
    var stockID: String
    var name: String
    var kindRaw: String
    var threshold: Double
    var enabled: Bool
    var lastKey: String
    var createdAt: Date
    init(info: StockInfo, kind: AlertKind, threshold: Double) {
        ruleID = UUID(); stockID = info.stock.id; name = info.name; kindRaw = kind.rawValue
        self.threshold = threshold; enabled = true; lastKey = ""; createdAt = .now
    }
    var rule: AlertRule? {
        guard let stock = StockID(id: stockID), let kind = AlertKind(rawValue: kindRaw) else { return nil }
        return AlertRule(id: ruleID, stock: stock, kind: kind, threshold: threshold)
    }
}

@Model
final class SavedReport {
    var kindRaw: String
    var title: String
    var body: String
    var engine: String
    var createdAt: Date
    init(kind: ReportKind, title: String, body: String, engine: String) {
        kindRaw = kind.rawValue; self.title = title; self.body = body; self.engine = engine; createdAt = .now
    }
}
