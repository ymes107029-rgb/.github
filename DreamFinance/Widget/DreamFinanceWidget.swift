import WidgetKit
import SwiftUI
import AppIntents
import DreamFinanceCore

struct StockOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { SharedContainer.snapshot?.quotes.map(\.stock.id) ?? [] }
}

struct SelectStockIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "選擇股票"
    @Parameter(title: "股票", optionsProvider: StockOptions())
    var stockID: String?
}

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    var stockID: String?
    var quote: Quote? {
        snapshot?.quotes.first { $0.stock.id == stockID } ?? snapshot?.quotes.first
    }
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, snapshot: nil) }
    func snapshot(for configuration: SelectStockIntent, in context: Context) async -> Entry {
        Entry(date: .now, snapshot: SharedContainer.snapshot, stockID: configuration.stockID)
    }
    func timeline(for configuration: SelectStockIntent, in context: Context) async -> Timeline<Entry> {
        Timeline(entries: [await snapshot(for: configuration, in: context)], policy: .after(.now.addingTimeInterval(1800)))
    }
}

private struct Stamp: View {
    let date: Date
    var demo = false
    var body: some View {
        Text(demo ? "展示資料" : "更新 \(date.formatted(.dateTime.month().day().hour().minute()))")
            .font(.caption2).foregroundStyle(demo ? .yellow : .gray)
    }
}

private struct Row: View {
    let name: String
    let value: Double
    let change: Double?
    let percent: Double?
    var body: some View {
        HStack {
            Text(name).font(.caption).lineLimit(1)
            Spacer()
            Text(value.priceText).font(.caption.monospacedDigit().bold())
            Text(percent.map { $0.signedText + "%" } ?? "—").font(.caption2.monospacedDigit())
                .frame(width: 56, alignment: .trailing)
                .foregroundStyle(Color.trend(change))
        }
    }
}

struct WidgetView: View {
    let entry: Entry
    let style: Style
    enum Style { case price, watchlist, market }
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let snapshot = entry.snapshot, !snapshot.quotes.isEmpty || !snapshot.indices.isEmpty {
                content(snapshot)
            } else {
                Text("開啟 Dream Finance 以載入資料").font(.caption)
            }
        }
        .environment(\.colorScheme, .dark)
        .containerBackground(Color.navy, for: .widget)
    }

    private var isDemo: Bool { entry.snapshot?.quotes.contains { $0.freshness == .demo } ?? false }

    @ViewBuilder private func content(_ snapshot: WidgetSnapshot) -> some View {
        switch family {
        case .accessoryInline:
            if let q = entry.quote { Text("\(isDemo ? "展示 " : "")\(q.stock.code) \(q.price.priceText) \(q.changePercent?.signedText ?? "")%") }
        case .accessoryCircular:
            if let q = entry.quote {
                VStack { Text(isDemo ? "展示" : q.stock.code).font(.caption2); Text(q.price.formatted(.number.precision(.fractionLength(0)))).bold() }
            }
        case .accessoryRectangular:
            if let q = entry.quote {
                VStack(alignment: .leading) {
                    Text("\(isDemo ? "展示 " : "")\(q.name)").font(.caption).lineLimit(1)
                    Text(q.price.priceText).font(.headline)
                    Text(changeText(q.change, q.changePercent)).font(.caption2)
                }
            }
        default:
            switch style {
            case .price: price
            case .watchlist:
                VStack(alignment: .leading, spacing: 6) {
                    Text("自選股").font(.caption.bold())
                    ForEach(snapshot.quotes.prefix(4), id: \.stock) { Row(name: $0.name, value: $0.price, change: $0.change, percent: $0.changePercent) }
                    Spacer(minLength: 0)
                    Stamp(date: snapshot.updatedAt, demo: isDemo)
                }
            case .market:
                VStack(alignment: .leading, spacing: 6) {
                    Text("市場摘要").font(.headline)
                    ForEach(snapshot.indices.prefix(5)) { Row(name: $0.name, value: $0.value, change: $0.change, percent: $0.changePercent) }
                    Divider()
                    ForEach(snapshot.quotes.prefix(6), id: \.stock) { Row(name: $0.name, value: $0.price, change: $0.change, percent: $0.changePercent) }
                    Spacer(minLength: 0)
                    Stamp(date: snapshot.updatedAt, demo: isDemo)
                }
            }
        }
    }

    @ViewBuilder private var price: some View {
        if let q = entry.quote {
            VStack(alignment: .leading, spacing: 3) {
                Text(q.name).font(.caption.bold()).lineLimit(1)
                Text(q.stock.code).font(.caption2).foregroundStyle(.gray)
                Spacer(minLength: 0)
                Text(q.price.priceText).font(.title2.bold().monospacedDigit()).minimumScaleFactor(0.6)
                    .foregroundStyle(Color.trend(q.change))
                Text(changeText(q.change, q.changePercent)).font(.caption2).foregroundStyle(Color.trend(q.change))
                Text("\(q.freshness.label) \(q.asOf.dayString(in: q.stock.market))").font(.system(size: 9)).foregroundStyle(q.freshness == .demo ? .yellow : .gray)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct PriceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "price", intent: SelectStockIntent.self, provider: Provider()) { WidgetView(entry: $0, style: .price) }
            .configurationDisplayName("股票價格")
            .description("單一股票報價，含鎖定畫面樣式")
            .supportedFamilies([.systemSmall, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

struct WatchlistWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "watchlist", intent: SelectStockIntent.self, provider: Provider()) { WidgetView(entry: $0, style: .watchlist) }
            .configurationDisplayName("自選股")
            .supportedFamilies([.systemMedium])
    }
}

struct MarketWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "market", intent: SelectStockIntent.self, provider: Provider()) { WidgetView(entry: $0, style: .market) }
            .configurationDisplayName("市場摘要")
            .supportedFamilies([.systemLarge])
    }
}

@main
struct DreamFinanceWidgets: WidgetBundle {
    var body: some Widget {
        PriceWidget()
        WatchlistWidget()
        MarketWidget()
    }
}
