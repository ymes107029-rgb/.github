import SwiftUI
import SwiftData
import DreamFinanceCore

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @State private var indices: [MarketIndex] = []
    @State private var breadth: MarketBreadth?
    @State private var watch: [StockInfo] = []
    @State private var quotes: [String: Quote] = [:]
    @State private var errors: [String: String] = [:]
    @State private var news: [NewsItem] = []
    @State private var messages: [String] = []
    @State private var summary = ""
    @State private var summarizing = false
    @State private var loading = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if model.demoMode { DemoBanner() }
                    indexCard
                    breadthCard
                    watchCard
                    summaryCard
                    newsCard
                    ForEach(messages, id: \.self) { ErrorText(message: $0) }
                }
                .padding()
            }
            .pageBackground()
            .navigationTitle("Dream Finance")
            .refreshable { await load() }
            .task(id: model.dataVersion) { await load() }
        }
    }

    private var indexCard: some View {
        Card(title: "市場指數") {
            if indices.isEmpty {
                Text(model.demoMode ? "展示模式不顯示指數" : loading ? "載入中…" : "目前沒有指數資料").foregroundStyle(.secondary)
            }
            ForEach(indices) { index in
                HStack {
                    VStack(alignment: .leading) {
                        Text(index.name)
                        Text("\(index.source)・\(index.asOf.formatted(date: .numeric, time: .omitted)) 收盤").font(.caption2).foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text(index.value.priceText).monospacedDigit().bold()
                        Text(changeText(index.change, index.changePercent)).font(.caption.monospacedDigit())
                    }.foregroundStyle(Color.trend(index.change))
                }
            }
        }
    }

    @ViewBuilder private var breadthCard: some View {
        if let b = breadth {
            Card(title: "上市漲跌家數（普通股）") {
                HStack {
                    Text("上漲 \(b.advancing)").foregroundStyle(Color.trend(1))
                    Spacer()
                    Text("持平 \(b.unchanged)").foregroundStyle(.secondary)
                    Spacer()
                    Text("下跌 \(b.declining)").foregroundStyle(Color.trend(-1))
                }
                GeometryReader { geo in
                    let total = max(1, b.advancing + b.declining + b.unchanged)
                    HStack(spacing: 0) {
                        Color.trend(1).frame(width: geo.size.width * Double(b.advancing) / Double(total))
                        Color.gray.frame(width: geo.size.width * Double(b.unchanged) / Double(total))
                        Color.trend(-1)
                    }
                }
                .frame(height: 8).clipShape(Capsule())
                Text("資料日期 \(b.asOf.dayString(in: .twse))").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    private var watchCard: some View {
        Card(title: "自選股摘要") {
            if watch.isEmpty { Text("尚未加入自選股，請到「自選股」分頁新增。").foregroundStyle(.secondary) }
            ForEach(watch.prefix(5)) { info in
                NavigationLink { StockDetailView(info: info) } label: {
                    QuoteRow(info: info, quote: quotes[info.id], error: errors[info.id])
                }.buttonStyle(.plain)
            }
        }
    }

    private var summaryCard: some View {
        Card(title: "AI 市場摘要") {
            if !summary.isEmpty { Text(LocalizedStringKey(summary)).font(.footnote).textSelection(.enabled) }
            Button(summarizing ? "整理中…" : "產生摘要") { Task { await summarize() } }
                .disabled(summarizing || loading || model.demoMode || (indices.isEmpty && news.isEmpty))
            if !model.hasClaudeKey { Text("未設定 Claude 金鑰時，僅整理數字，不做 AI 解讀。").font(.caption2).foregroundStyle(.secondary) }
        }
    }

    private var newsCard: some View {
        Card(title: "市場新聞") {
            if news.isEmpty { Text("沒有新聞資料").foregroundStyle(.secondary) }
            ForEach(news.prefix(6)) { NewsRow(item: $0) }
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        messages = []
        summary = ""
        watch = Monitor.watchedStocks(model: model, context: context)
        if model.demoMode {
            indices = []; breadth = nil; news = []
        } else {
            var found: [MarketIndex] = []
            if model.showTaiwan {
                do { found += try await model.service.taiwan.indices() } catch { messages.append("台股指數：\(error.localizedDescription)") }
                breadth = (try? await model.service.taiwan.allQuotes(.twse)).flatMap { TaiwanProvider.breadth($0) }
            }
            if model.showUS {
                do { found += try await model.service.usIndices() } catch { messages.append("美股指數：\(error.localizedDescription)") }
            }
            indices = found
            var items: [NewsItem] = []
            if model.showTaiwan { items += (try? await model.service.taiwan.announcements(.twse)) ?? [] }
            if model.showUS { items += (try? await model.service.finnhub.marketNews()) ?? [] }
            news = NewsClassifier.dedupe(items)
        }
        for info in watch.prefix(5) {
            do { quotes[info.id] = try await model.service.quote(info.stock, name: info.name); errors[info.id] = nil }
            catch { errors[info.id] = error.localizedDescription }
        }
    }

    private func summarize() async {
        summarizing = true
        defer { summarizing = false }
        var lines = indices.map { "\($0.name) \($0.value.priceText) \($0.changePercent.signedText)%（\($0.asOf.formatted(date: .numeric, time: .omitted))，\($0.source)）" }
        if let b = breadth { lines.append("上市普通股：上漲 \(b.advancing) 家、下跌 \(b.declining) 家、持平 \(b.unchanged) 家") }
        guard model.hasClaudeKey else { summary = lines.joined(separator: "\n"); return }
        lines += news.prefix(20).map { "新聞〔\($0.source) \($0.publishedAt.formatted(date: .numeric, time: .omitted))〕\($0.title)" }
        do { summary = try await model.claude.analyze(data: lines.joined(separator: "\n"), task: "請用 200 字以內摘要今日市場狀況。") }
        catch { summary = error.localizedDescription }
    }
}
