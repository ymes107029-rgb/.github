import Foundation

/// 技術指標。回傳陣列與輸入等長，資料不足的位置為 nil。
public enum Indicators {
    public static func sma(_ values: [Double], period: Int) -> [Double?] {
        var out = [Double?](repeating: nil, count: values.count)
        guard period > 0, values.count >= period else { return out }
        var sum = 0.0
        for i in values.indices {
            sum += values[i]
            if i >= period { sum -= values[i - period] }
            if i >= period - 1 { out[i] = sum / Double(period) }
        }
        return out
    }

    /// 以前 period 筆的簡單平均為起始值。
    public static func ema(_ values: [Double], period: Int) -> [Double?] {
        var out = [Double?](repeating: nil, count: values.count)
        guard period > 0, values.count >= period else { return out }
        let k = 2.0 / Double(period + 1)
        var previous = values[0..<period].reduce(0, +) / Double(period)
        out[period - 1] = previous
        for i in period..<values.count {
            previous = (values[i] - previous) * k + previous
            out[i] = previous
        }
        return out
    }

    /// Wilder 平滑法 RSI。
    public static func rsi(_ closes: [Double], period: Int = 14) -> [Double?] {
        var out = [Double?](repeating: nil, count: closes.count)
        guard period > 0, closes.count > period else { return out }
        var gain = 0.0, loss = 0.0
        for i in 1...period {
            let d = closes[i] - closes[i - 1]
            gain += max(d, 0); loss += max(-d, 0)
        }
        gain /= Double(period); loss /= Double(period)
        func value() -> Double {
            if gain == 0 && loss == 0 { return 50 }
            return loss == 0 ? 100 : 100 - 100 / (1 + gain / loss)
        }
        out[period] = value()
        for i in (period + 1)..<closes.count {
            let d = closes[i] - closes[i - 1]
            gain = (gain * Double(period - 1) + max(d, 0)) / Double(period)
            loss = (loss * Double(period - 1) + max(-d, 0)) / Double(period)
            out[i] = value()
        }
        return out
    }

    public struct MACD: Sendable {
        public let dif, signal, histogram: [Double?]
    }

    public static func macd(_ closes: [Double], fast: Int = 12, slow: Int = 26, signal: Int = 9) -> MACD {
        let f = ema(closes, period: fast), s = ema(closes, period: slow)
        let dif: [Double?] = closes.indices.map { i in
            guard let a = f[i], let b = s[i] else { return nil }
            return a - b
        }
        var line = [Double?](repeating: nil, count: closes.count)
        if let start = dif.firstIndex(where: { $0 != nil }) {
            let tail = ema(dif[start...].compactMap { $0 }, period: signal)
            for (offset, v) in tail.enumerated() { line[start + offset] = v }
        }
        let histogram: [Double?] = closes.indices.map { i in
            guard let d = dif[i], let l = line[i] else { return nil }
            return d - l
        }
        return MACD(dif: dif, signal: line, histogram: histogram)
    }

    public struct KD: Sendable {
        public let k, d: [Double?]
    }

    /// 台股常用 KD(9,3,3)，初始值 50。
    public static func kd(_ candles: [Candle], period: Int = 9) -> KD {
        var ks = [Double?](repeating: nil, count: candles.count)
        var ds = ks
        var k = 50.0, d = 50.0
        guard period > 0, candles.count >= period else { return KD(k: ks, d: ds) }
        for i in (period - 1)..<candles.count {
            let window = candles[(i - period + 1)...i]
            let low = window.map(\.low).min()!, high = window.map(\.high).max()!
            let rsv = high == low ? 50 : (candles[i].close - low) / (high - low) * 100
            k = k * 2 / 3 + rsv / 3
            d = d * 2 / 3 + k / 3
            ks[i] = k; ds[i] = d
        }
        return KD(k: ks, d: ds)
    }

    /// 日報酬標準差年化（%）。
    public static func annualizedVolatility(_ closes: [Double], window: Int = 60) -> Double? {
        let recent = Array(closes.suffix(window + 1))
        guard recent.count >= 20 else { return nil }
        let returns = (1..<recent.count).map { recent[$0] / recent[$0 - 1] - 1 }
        let mean = returns.reduce(0, +) / Double(returns.count)
        let variance = returns.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(returns.count - 1)
        return variance.squareRoot() * 252.0.squareRoot() * 100
    }

    /// 區間最大回撤（%，正值）。
    public static func maxDrawdown(_ closes: [Double]) -> Double? {
        guard var peak = closes.first else { return nil }
        var worst = 0.0
        for close in closes {
            peak = max(peak, close)
            worst = max(worst, (peak - close) / peak * 100)
        }
        return worst
    }

    public static func returnPercent(_ closes: [Double], days: Int) -> Double? {
        guard closes.count > days, let last = closes.last else { return nil }
        let base = closes[closes.count - 1 - days]
        return base == 0 ? nil : (last / base - 1) * 100
    }
}
