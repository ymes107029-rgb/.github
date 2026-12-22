import SwiftUI
import Charts
import DreamFinanceCore

struct FundamentalsView: View {
    let data: StockDataset

    var body: some View {
        if data.valuation == nil && data.financials.isEmpty {
            Card { Text("沒有取得基本面資料（ETF 與部分公司沒有財報資料）").foregroundStyle(.secondary) }
        }
        if let v = data.valuation {
            Card(title: "估值") {
                row("本益比", v.peRatio)
                row("股價淨值比", v.pbRatio)
                row("殖利率 %", v.dividendYield)
                Text("來源：\(v.source)").font(.caption2).foregroundStyle(.secondary)
            }
        }
        if let p = data.financials.last {
            Card(title: "最近一期（\(p.period)）") {
                amount("營業收入", p.revenue)
                row("EPS", p.eps)
                row("毛利率 %", p.grossMargin)
                row("營業利益率 %", p.operatingMargin)
                row("單季 ROE %", p.quarterlyROE)
                row("負債比率 %", p.debtRatio)
            }
            Card(title: p.cashFlowIsCumulative ? "現金流量（年初至今累計）" : "現金流量") {
                amount("營業活動", p.operatingCashFlow)
                amount("投資活動", p.investingCashFlow)
                amount("籌資活動", p.financingCashFlow)
            }
            Card(title: "營收趨勢（億 \(data.info.stock.market.currency)）") {
                Chart(data.financials.suffix(8)) { period in
                    if let revenue = period.revenue {
                        BarMark(x: .value("期間", String(period.period.prefix(7))), y: .value("營收", revenue / 1e8))
                    }
                }.frame(height: 150)
            }
            Card(title: "EPS 趨勢") {
                Chart(data.financials.suffix(8)) { period in
                    if let eps = period.eps {
                        BarMark(x: .value("期間", String(period.period.prefix(7))), y: .value("EPS", eps))
                            .foregroundStyle(Color.trend(eps))
                    }
                }.frame(height: 130)
            }
        }
    }

    private func row(_ title: String, _ value: Double?) -> some View {
        LabeledContent(title, value: value?.priceText ?? "無資料")
    }
    private func amount(_ title: String, _ value: Double?) -> some View {
        LabeledContent(title, value: value.map { "\(($0 / 1e8).priceText) 億" } ?? "無資料")
    }
}
