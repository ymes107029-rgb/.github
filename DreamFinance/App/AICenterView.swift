import SwiftUI
import SwiftData
import DreamFinanceCore

/// 簡易 Markdown：標題、清單與粗體。
struct MarkdownText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(text.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                if line.hasPrefix("#") {
                    Text(line.drop { $0 == "#" || $0 == " " }).font(.headline).padding(.top, 6)
                } else if line.hasPrefix("|") {
                    Text(line).font(.system(.caption2, design: .monospaced))
                } else if !line.isEmpty {
                    Text(LocalizedStringKey(line.hasPrefix("- ") ? "• " + line.dropFirst(2) : line)).font(.footnote)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }
}

struct AICenterView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \SavedReport.createdAt, order: .reverse) private var reports: [SavedReport]
    @State private var kind = ReportKind.comprehensive
    @State private var chosen: Set<String> = []
    @State private var stocks: [StockInfo] = []
    @State private var useClaude = false
    @State private var working = false
    @State private var message: String?

    private var limit: Int { kind == .compare ? 4 : 5 }

    var body: some View {
        NavigationStack {
            List {
                if model.demoMode { DemoBanner() }
                Section("分析類型") {
                    Picker("類型", selection: $kind) { ForEach(ReportKind.allCases) { Text($0.label).tag($0) } }
                    Toggle("使用 Claude AI", isOn: $useClaude).disabled(!model.hasClaudeKey || model.demoMode)
                    if !model.hasClaudeKey { Text("到「設定」輸入 Claude API 金鑰即可啟用；未啟用時使用內建規則分析。").font(.caption).foregroundStyle(.secondary) }
                    if useClaude { Text("所選股票的行情、財報與新聞會傳送到 Anthropic API，費用由您的金鑰帳戶支付。").font(.caption).foregroundStyle(.secondary) }
                }
                Section("選擇股票（最多 \(limit) 檔）") {
                    if stocks.isEmpty { Text("請先加入自選股").foregroundStyle(.secondary) }
                    ForEach(stocks) { info in
                        Button {
                            if chosen.contains(info.id) { chosen.remove(info.id) } else if chosen.count < limit { chosen.insert(info.id) }
                        } label: {
                            HStack {
                                Text("\(info.name)（\(info.stock.code)）")
                                Spacer()
                                if chosen.contains(info.id) { Image(systemName: "checkmark") }
                            }
                        }
                    }
                    Button(working ? "分析中…" : "產生報告") { Task { await generate() } }
                        .disabled(working || chosen.isEmpty || (kind == .compare && chosen.count < 2))
                    if let message { ErrorText(message: message) }
                }
                Section("歷史報告") {
                    if reports.isEmpty { Text("尚無報告").foregroundStyle(.secondary) }
                    ForEach(reports) { report in
                        NavigationLink {
                            ScrollView { MarkdownText(report.body).padding() }
                                .pageBackground()
                                .navigationTitle(report.title)
                                .toolbar { ShareLink(item: report.body) }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(report.title)
                                Text("\(report.createdAt.formatted())・\(report.engine)").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in offsets.forEach { context.delete(reports[$0]) }; try? context.save() }
                }
            }
            .pageBackground()
            .navigationTitle("AI 分析中心")
            .onAppear {
                stocks = Monitor.watchedStocks(model: model, context: context)
                chosen.formIntersection(stocks.map(\.id))
            }
        }
    }

    private func generate() async {
        working = true
        message = nil
        defer { working = false }
        var sets: [StockDataset] = []
        for info in stocks.filter({ chosen.contains($0.id) }).prefix(limit) {
            sets.append(await model.service.dataset(info))
        }
        var body = ReportEngine.report(kind, datasets: sets)
        var engine = "內建規則分析"
        if useClaude && model.hasClaudeKey && !model.demoMode {
            do {
                let ai = try await model.claude.analyze(data: body, task: "請依資料撰寫「\(kind.label)」。")
                body = ai + "\n\n---\n## 原始資料摘要\n" + body
                engine = "Claude（\(model.claudeModel)）"
            } catch {
                message = "AI 分析失敗，已改存內建分析：\(error.localizedDescription)"
            }
        }
        let title = "\(kind.label)・\(sets.map(\.info.stock.code).joined(separator: "、"))"
        context.insert(SavedReport(kind: kind, title: title, body: body, engine: engine))
        try? context.save()
    }
}
