import SwiftUI
import SwiftData
import DreamFinanceCore

private enum DetailTab: String, CaseIterable { case chart = "走勢", fundamental = "基本面", news = "新聞", analysis = "分析" }
private enum ChartRange: Int, CaseIterable {
    case month = 22, quarter = 66, half = 132, year = 250
    var label: String { self == .month ? "1月" : self == .quarter ? "3月" : self == .half ? "6月" : "1年" }
}

struct StockDetailView: View {
    let info: StockInfo
    @Environment(AppModel.self) private var model
    @State private var data: StockDataset?
    @State private var tab = DetailTab.chart
    @State private var range = ChartRange.quarter
    @State private var addAlert = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if DemoData.isDemo(info.stock) { DemoBanner() }
                if let data {
                    header(data)
                    Picker("內容", selection: $tab) { ForEach(DetailTab.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .pickerStyle(.segmented)
                    switch tab {
                    case .chart: chart(data)
                    case .fundamental: FundamentalsView(data: data)
                    case .news:
                        Card(title: "相關新聞") {
                            if data.news.isEmpty { Text("沒有取得近期新聞").foregroundStyle(.secondary) }
                            ForEach(data.news.prefix(30)) { NewsRow(item: $0) }
                        }
                    case .analysis:
                        Card { MarkdownText(ReportEngine.report(.comprehensive, datasets: [data])) }
                    }
                    ForEach(data.issues, id: \.self) { ErrorText(message: $0) }
                } else {
                    ProgressView("載入中…").padding(40)
                }
            }
            .padding()
            .animation(.default, value: tab)
        }
        .pageBackground()
        .navigationTitle("\(info.name) \(info.stock.code)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button { addAlert = true } label: { Image(systemName: "bell.badge") }.disabled(DemoData.isDemo(info.stock)) }
        .sheet(isPresented: $addAlert) { AlertEditor(info: info) }
        .task(id: model.dataVersion) { data = await model.service.dataset(info) }
        .refreshable { data = await model.service.dataset(info) }
    }

    private func header(_ data: StockDataset) -> some View {
        Card {
            if let q = data.quote {
                HStack(alignment: .firstTextBaseline) {
                    Text(q.price.priceText).font(.system(size: 36, weight: .bold).monospacedDigit())
                    Text(info.stock.market.currency).font(.caption)
                    Spacer()
                    Text(changeText(q.change, q.changePercent)).font(.headline.monospacedDigit())
                }.foregroundStyle(Color.trend(q.change))
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 4) {
                    GridRow { cell("開盤", q.open?.priceText); cell("最高", q.high?.priceText) }
                    GridRow { cell("最低", q.low?.priceText); cell(q.freshness == .realtime ? "昨收" : "收盤", (q.freshness == .realtime ? q.previousClose : q.price)?.priceText) }
                    GridRow { cell("成交量", q.volume.map { $0.formatted(.number.notation(.compactName)) }); cell("來源", q.source) }
                }
                FreshnessTag(quote: q)
            } else {
                Text("沒有報價資料").foregroundStyle(.secondary)
            }
        }
    }

    private func cell(_ title: String, _ value: String?) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Text(value ?? "—").monospacedDigit()
        }.font(.footnote)
    }

    @ViewBuilder private func chart(_ data: StockDataset) -> some View {
        if data.candles.isEmpty {
            Card { Text("沒有歷史行情").foregroundStyle(.secondary) }
        } else {
            Picker("區間", selection: $range) { ForEach(ChartRange.allCases, id: \.self) { Text($0.label).tag($0) } }
                .pickerStyle(.segmented)
            StockCharts(points: ChartPoint.build(data.candles, visible: range.rawValue))
            Text("歷史日線\(DemoData.isDemo(info.stock) ? "（展示資料）" : "：FinMind，未還原除權息")").font(.caption2).foregroundStyle(.secondary)
        }
    }
}
