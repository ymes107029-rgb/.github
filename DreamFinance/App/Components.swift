import SwiftUI
import DreamFinanceCore

struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Text(title).font(.headline) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(scheme == .dark ? Color.navyCard : Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct PageBackground: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background((scheme == .dark ? Color.navy : Color(.systemGroupedBackground)).ignoresSafeArea())
    }
}
extension View { func pageBackground() -> some View { modifier(PageBackground()) } }

struct DemoBanner: View {
    var body: some View {
        Label("展示模式：以下公司與數字皆為虛構，不是真實行情", systemImage: "exclamationmark.triangle.fill")
            .font(.footnote.bold())
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(8)
            .background(.yellow, in: RoundedRectangle(cornerRadius: 8))
    }
}

struct FreshnessTag: View {
    let quote: Quote
    var body: some View {
        Text("\(quote.freshness.label)・\(quote.asOf.dayString(in: quote.stock.market))\(quote.isStale ? "・快取" : "")")
            .font(.caption2)
            .foregroundStyle(quote.isStale || quote.freshness == .demo ? .orange : .secondary)
    }
}

struct QuoteRow: View {
    let info: StockInfo
    let quote: Quote?
    let error: String?
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(info.name).font(.body.weight(.semibold)).lineLimit(1)
                Text("\(info.stock.code)・\(info.stock.market.displayName)").font(.caption).foregroundStyle(.secondary)
                if let quote { FreshnessTag(quote: quote) }
                if let error { Text(error).font(.caption2).foregroundStyle(.orange) }
            }
            Spacer()
            if let quote {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(quote.price.priceText).font(.title3.monospacedDigit().bold())
                    Text(changeText(quote.change, quote.changePercent)).font(.caption.monospacedDigit())
                }
                .foregroundStyle(Color.trend(quote.change))
                .contentTransition(.numericText())
            } else if error == nil {
                ProgressView()
            }
        }
    }
}

struct NewsRow: View {
    let item: NewsItem
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.title).font(.subheadline.weight(.medium))
            HStack {
                Text(item.category.label).padding(.horizontal, 5).background(.blue.opacity(0.2), in: Capsule())
                Text("\(item.source)・\(item.publishedAt.formatted(date: .numeric, time: .omitted))")
            }
            .font(.caption2).foregroundStyle(.secondary)
            if let url = item.url { Link("閱讀原文", destination: url).font(.caption) }
        }
    }
}

struct ErrorText: View {
    let message: String
    var body: some View {
        Label(message, systemImage: "wifi.exclamationmark").font(.footnote).foregroundStyle(.orange)
    }
}
