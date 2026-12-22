import Foundation

enum Parse {
    /// 將 "1,234.50"、"+2.0"、"--"、"" 等字串轉為數值。
    static func number(_ value: Any?) -> Double? {
        if let n = value as? NSNumber { return n.doubleValue.isFinite ? n.doubleValue : nil }
        guard let s = value as? String else { return nil }
        let cleaned = s.replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "%", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard let d = Double(cleaned), d.isFinite else { return nil }
        return d
    }

    static func string(_ value: Any?) -> String? {
        guard let s = (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        return s
    }

    static func calendar(_ timeZone: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = timeZone
        return c
    }

    /// 民國日期 "1150105" 或 "115/01/05"。
    static func rocDate(_ value: Any?, timeZone: TimeZone = Market.twse.timeZone) -> Date? {
        guard let s = string(value) else { return nil }
        let digits = s.filter(\.isNumber)
        guard digits.count == 6 || digits.count == 7, let n = Int(digits) else { return nil }
        let parts = DateComponents(year: n / 10000 + 1911, month: n / 100 % 100, day: n % 100, hour: 13, minute: 30)
        guard (1...12).contains(parts.month!), (1...31).contains(parts.day!) else { return nil }
        return calendar(timeZone).date(from: parts)
    }

    /// ISO 日期 "2026-01-05"（可帶時間 " 13:00:00"）。
    static func isoDate(_ value: Any?, timeZone: TimeZone) -> Date? {
        guard let s = string(value) else { return nil }
        let nums = s.split { !$0.isNumber }.compactMap { Int($0) }
        guard nums.count >= 3, (1...12).contains(nums[1]), (1...31).contains(nums[2]) else { return nil }
        var parts = DateComponents(year: nums[0], month: nums[1], day: nums[2])
        if nums.count >= 5 { parts.hour = nums[3]; parts.minute = nums[4] }
        return calendar(timeZone).date(from: parts)
    }

    static func dayString(_ date: Date, timeZone: TimeZone) -> String {
        let c = calendar(timeZone).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    static func json(_ data: Data, source: String) throws -> Any {
        do { return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) }
        catch { throw DataError.invalidData(source) }
    }

    /// 物件陣列；鍵值前後空白會移除（政府開放資料偶有 "主旨 " 這類欄位名）。
    static func rows(_ object: Any, source: String) throws -> [[String: Any]] {
        guard let array = object as? [[String: Any]] else { throw DataError.invalidData(source) }
        return array.map { row in
            Dictionary(row.map { ($0.key.trimmingCharacters(in: .whitespaces), $0.value) }, uniquingKeysWith: { a, _ in a })
        }
    }
}

public extension Date {
    func dayString(in market: Market) -> String { Parse.dayString(self, timeZone: market.timeZone) }
}
