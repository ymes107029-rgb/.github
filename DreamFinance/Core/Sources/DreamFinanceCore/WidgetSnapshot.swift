import Foundation

/// App 寫入、Widget 讀取的共享快照。
public struct WidgetSnapshot: Codable, Sendable {
    public var quotes: [Quote]
    public var indices: [MarketIndex]
    public var updatedAt: Date
    public init(quotes: [Quote], indices: [MarketIndex], updatedAt: Date) {
        self.quotes = quotes; self.indices = indices; self.updatedAt = updatedAt
    }

    static let fileName = "widget-snapshot.json"

    public func save(to directory: URL) throws {
        try JSONEncoder().encode(self).write(to: directory.appendingPathComponent(Self.fileName), options: .atomic)
    }
    public static func load(from directory: URL) -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: directory.appendingPathComponent(fileName)) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
