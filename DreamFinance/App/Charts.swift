import SwiftUI
import Charts
import DreamFinanceCore

struct ChartPoint: Identifiable {
    let candle: Candle
    let ma5, ma10, ma20, ma60, rsi, dif, signal, histogram, k, d: Double?
    var id: Date { candle.date }

    /// 先以完整歷史計算指標，再截取顯示區間，避免區間開頭失真。
    static func build(_ candles: [Candle], visible: Int) -> [ChartPoint] {
        let closes = candles.map(\.close)
        let m5 = Indicators.sma(closes, period: 5), m10 = Indicators.sma(closes, period: 10)
        let m20 = Indicators.sma(closes, period: 20), m60 = Indicators.sma(closes, period: 60)
        let rsi = Indicators.rsi(closes), macd = Indicators.macd(closes), kd = Indicators.kd(candles)
        return candles.indices.suffix(visible).map { i in
            ChartPoint(candle: candles[i], ma5: m5[i], ma10: m10[i], ma20: m20[i], ma60: m60[i], rsi: rsi[i],
                       dif: macd.dif[i], signal: macd.signal[i], histogram: macd.histogram[i], k: kd.k[i], d: kd.d[i])
        }
    }
}

private struct Line: ChartContent {
    let points: [ChartPoint]
    let name: String
    let value: KeyPath<ChartPoint, Double?>
    var body: some ChartContent {
        ForEach(points) { p in
            if let y = p[keyPath: value] {
                LineMark(x: .value("日期", p.candle.date), y: .value(name, y), series: .value("線", name))
                    .foregroundStyle(by: .value("線", name))
            }
        }
    }
}

struct StockCharts: View {
    let points: [ChartPoint]
    @State private var selected: Date?

    private var picked: ChartPoint? {
        guard let selected else { return points.last }
        return points.min { abs($0.candle.date.timeIntervalSince(selected)) < abs($1.candle.date.timeIntervalSince(selected)) }
    }

    var body: some View {
        Card(title: "K 線與均線") {
            if let p = picked {
                Text("\(p.candle.date.formatted(date: .numeric, time: .omitted))　開 \(p.candle.open.priceText)　高 \(p.candle.high.priceText)　低 \(p.candle.low.priceText)　收 \(p.candle.close.priceText)")
                    .font(.caption.monospacedDigit())
            }
            Chart {
                ForEach(points) { p in
                    let color = Color.trend(p.candle.close - p.candle.open)
                    RuleMark(x: .value("日期", p.candle.date), yStart: .value("低", p.candle.low), yEnd: .value("高", p.candle.high))
                        .foregroundStyle(color)
                    RectangleMark(x: .value("日期", p.candle.date), yStart: .value("開", p.candle.open), yEnd: .value("收", p.candle.close), width: .ratio(0.7))
                        .foregroundStyle(color)
                }
                Line(points: points, name: "MA5", value: \.ma5)
                Line(points: points, name: "MA10", value: \.ma10)
                Line(points: points, name: "MA20", value: \.ma20)
                Line(points: points, name: "MA60", value: \.ma60)
                if selected != nil, let p = picked {
                    RuleMark(x: .value("選取", p.candle.date)).foregroundStyle(.gray.opacity(0.5))
                }
            }
            .chartForegroundStyleScale(["MA5": .yellow, "MA10": .cyan, "MA20": .purple, "MA60": .orange])
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXSelection(value: $selected)
            .frame(height: 260)
        }
        Card(title: "成交量") {
            Chart(points) {
                BarMark(x: .value("日期", $0.candle.date), y: .value("量", $0.candle.volume))
                    .foregroundStyle(Color.trend($0.candle.close - $0.candle.open))
            }.frame(height: 90)
        }
        Card(title: "RSI(14)　\(picked?.rsi?.priceText ?? "—")") {
            Chart {
                Line(points: points, name: "RSI", value: \.rsi)
                RuleMark(y: .value("超買", 70)).foregroundStyle(.gray.opacity(0.4))
                RuleMark(y: .value("超賣", 30)).foregroundStyle(.gray.opacity(0.4))
            }.chartYScale(domain: 0...100).chartLegend(.hidden).frame(height: 100)
        }
        Card(title: "MACD(12,26,9)") {
            Chart {
                ForEach(points) { p in
                    if let h = p.histogram {
                        BarMark(x: .value("日期", p.candle.date), y: .value("柱", h)).foregroundStyle(Color.trend(h))
                    }
                }
                Line(points: points, name: "DIF", value: \.dif)
                Line(points: points, name: "訊號", value: \.signal)
            }.frame(height: 120)
        }
        Card(title: "KD(9,3,3)　K \(picked?.k?.priceText ?? "—")　D \(picked?.d?.priceText ?? "—")") {
            Chart {
                Line(points: points, name: "K", value: \.k)
                Line(points: points, name: "D", value: \.d)
            }.chartYScale(domain: 0...100).frame(height: 110)
        }
    }
}
