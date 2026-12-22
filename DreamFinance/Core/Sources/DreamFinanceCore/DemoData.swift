import Foundation

/// 展示模式：虛構公司與虛構數字，代號一律以 DEMO 開頭，不可能與真實股票混淆。
public enum DemoData {
    public static let stocks: [StockInfo] = [
        StockInfo(stock: StockID(market: .twse, code: "DEMO1"), name: "展示電子（虛構）"),
        StockInfo(stock: StockID(market: .twse, code: "DEMO2"), name: "展示金控（虛構）"),
        StockInfo(stock: StockID(market: .us, code: "DEMO3"), name: "Sample Corp（虛構）"),
    ]

    public static func isDemo(_ stock: StockID) -> Bool { stock.code.hasPrefix("DEMO") }

    /// 固定演算法產生，每次結果相同。
    public static func candles(_ stock: StockID, count: Int = 250, end: Date = Date()) -> [Candle] {
        let calendar = Parse.calendar(stock.market.timeZone)
        var days: [Date] = []
        var day = calendar.startOfDay(for: end)
        while days.count < count {
            if !calendar.isDateInWeekend(day) { days.append(day) }
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var seed = stock.code.utf8.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1) }
        func random() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 11) / Double(1 << 53)
        }
        var close = 100.0
        return days.reversed().map { date in
            let open = close
            close = max(10, open * (1 + (random() - 0.49) * 0.04))
            return Candle(date: date, open: open, high: max(open, close) * (1 + random() * 0.01),
                          low: min(open, close) * (1 - random() * 0.01), close: close,
                          volume: (1000 + random() * 4000).rounded() * 1000)
        }
    }

    public static func quote(_ stock: StockID) -> Quote {
        let c = candles(stock, count: 2)
        let name = stocks.first { $0.stock == stock }?.name ?? "展示股票"
        return Quote(stock: stock, name: name, price: c[1].close, change: c[1].close - c[0].close, open: c[1].open,
                     high: c[1].high, low: c[1].low, volume: c[1].volume, asOf: c[1].date,
                     source: "展示資料", freshness: .demo)
    }
}
