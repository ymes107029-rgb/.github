import SwiftUI
import SwiftData
import DreamFinanceCore

struct NewsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @State private var items: [NewsItem] = []
    @State private var category: NewsCategory?
    @State private var problems: [String] = []
    @State private var loading = false
    @State private var summary = ""
    @State private var summarizing = false

    private var filtered: [NewsItem] { items.filter { category == nil || $0.category == category } }

    var body: some View {
        NavigationStack {
            List {
                if model.demoMode {
                    DemoBanner()
                    Text("展示模式不顯示新聞，避免虛構新聞。")
                }
                Picker("分類", selection: $category) {
                    Text("全部").tag(NewsCategory?.none)
                    ForEach(NewsCategory.allCases) { Text($0.label).tag(NewsCategory?.some($0)) }
                }
                if model.hasClaudeKey && !filtered.isEmpty {
                    Section("AI 新聞摘要") {
                        if !summary.isEmpty { MarkdownText(summary) }
                        Button(summarizing ? "整理中…" : "摘要目前列表（依標題與來源摘要）") { Task { await summarize() } }.disabled(summarizing)
                    }
                }
                if loading { ProgressView() }
                ForEach(problems, id: \.self) { ErrorText(message: $0) }
                if !loading && filtered.isEmpty && !model.demoMode { Text("這個分類目前沒有新聞").foregroundStyle(.secondary) }
                ForEach(filtered.prefix(80)) { NewsRow(item: $0) }
            }
            .pageBackground()
            .navigationTitle("財經新聞")
            .refreshable { await load() }
            .task(id: model.dataVersion) { await load() }
            .onChange(of: category) { summary = "" }
        }
    }

    private func load() async {
        guard !model.demoMode else { items = []; return }
        loading = true
        defer { loading = false }
        problems = []
        var found: [NewsItem] = []
        func collect(_ label: String, _ work: () async throws -> [NewsItem]) async {
            do { found += try await work() }
            catch DataError.empty {}
            catch {
                let text = "\(label)：\(error.localizedDescription)"
                if !problems.contains(text) { problems.append(text) }
            }
        }
        if model.showTaiwan {
            await collect("上市重大訊息") { try await model.service.taiwan.announcements(.twse) }
            await collect("上櫃重大訊息") { try await model.service.taiwan.announcements(.tpex) }
        }
        if model.showUS { await collect("美國市場新聞") { try await model.service.finnhub.marketNews() } }
        for info in Monitor.watchedStocks(model: model, context: context).prefix(8)
        where info.stock.market == .us ? model.showUS : model.showTaiwan {
            await collect(info.name) { try await model.service.news(info.stock) }
        }
        items = NewsClassifier.dedupe(found)
    }

    private func summarize() async {
        summarizing = true
        defer { summarizing = false }
        let data = filtered.prefix(30).map {
            "〔\($0.source) \($0.publishedAt.formatted(date: .numeric, time: .omitted))〕\($0.title)：\(String(($0.summary ?? "").prefix(200)))"
        }.joined(separator: "\n")
        do { summary = try await model.claude.analyze(data: data, task: "請分類摘要以下新聞重點，每點附來源與日期。") }
        catch { summary = error.localizedDescription }
    }
}
