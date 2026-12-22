import SwiftUI
import DreamFinanceCore

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var keys: [SecretKey: String] = [:]
    @State private var status: [String: String] = [:]
    @State private var checking = false
    @State private var saved = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
                Section("市場與清單") {
                    Toggle("顯示台股", isOn: $model.showTaiwan)
                    Toggle("顯示美股", isOn: $model.showUS)
                    NavigationLink("價格提醒管理") { AlertsView() }
                }
                Section("通知與更新") {
                    Toggle("價格與新聞通知", isOn: Binding(
                        get: { model.notificationsEnabled },
                        set: { on in
                            if on { Task { model.notificationsEnabled = await Monitor.requestPermission() } }
                            else { model.notificationsEnabled = false }
                        }))
                    Picker("更新頻率", selection: $model.refreshMinutes) {
                        ForEach([5, 15, 30, 60], id: \.self) { Text("\($0) 分鐘").tag($0) }
                    }
                    Toggle("自動產生日／週／月報告", isOn: $model.autoReports)
                }
                Section("外觀") {
                    Picker("主題", selection: $model.theme) { ForEach(AppTheme.allCases) { Text($0.label).tag($0) } }
                }
                Section {
                    field("Finnhub（美股）", .finnhub)
                    field("FinMind（選填，提高額度）", .finmind)
                    field("Claude（AI 分析，選填）", .claude)
                    Picker("Claude 模型", selection: $model.claudeModel) {
                        Text("Opus 5.6（預設）").tag("claude-opus-5-6")
                        Text("Sonnet 5.6").tag("claude-sonnet-5-6")
                    }
                    Button(saved ? "已儲存" : "儲存金鑰") {
                        for (key, value) in keys { Keychain.write(key, value.trimmingCharacters(in: .whitespacesAndNewlines)) }
                        model.reloadKeys()
                        saved = true
                    }
                } header: { Text("API 金鑰") } footer: {
                    Text("金鑰只存在本機 Keychain。申請：finnhub.io、finmindtrade.com、platform.claude.com")
                }
                Section("API 狀態") {
                    ForEach(status.keys.sorted(), id: \.self) { LabeledContent($0, value: status[$0] ?? "") }
                    Button(checking ? "檢查中…" : "檢查連線") { Task { await check() } }.disabled(checking)
                    Button("清除快取") { Task { await model.cache.clear() } }
                }
                Section("資料來源") {
                    Text("台股收盤、指數、估值、重大訊息：臺灣證券交易所、櫃買中心開放資料")
                    Text("台股歷史、財報、新聞與美股日線：FinMind")
                    Text("美股即時報價、新聞、財務：Finnhub")
                }.font(.footnote)
                Section {
                    Toggle("展示模式（虛構資料）", isOn: $model.demoMode)
                } footer: {
                    Text("僅供瀏覽介面。展示資料全部虛構，不會觸發提醒。")
                }
                Section { Text(ReportEngine.disclaimer).font(.caption) }
            }
            .pageBackground()
            .navigationTitle("設定")
            .onAppear { for key in SecretKey.allCases { keys[key] = Keychain.read(key) } }
        }
    }

    private func field(_ title: String, _ key: SecretKey) -> some View {
        SecureField(title, text: Binding(get: { keys[key] ?? "" }, set: { keys[key] = $0; saved = false }))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }

    private func check() async {
        checking = true
        defer { checking = false }
        await model.cache.clear()
        func probe(_ name: String, _ work: () async throws -> Void) async {
            do { try await work(); status[name] = "正常" } catch { status[name] = error.localizedDescription }
        }
        await probe("證交所") { _ = try await model.service.taiwan.indices() }
        await probe("櫃買中心") { _ = try await model.service.taiwan.allQuotes(.tpex) }
        await probe("FinMind") { _ = try await model.service.history(StockID(market: .twse, code: "2330"), days: 14) }
        await probe("Finnhub") { _ = try await model.service.finnhub.quote(StockID(market: .us, code: "AAPL"), name: "Apple") }
        status["Claude"] = model.hasClaudeKey ? "已設定金鑰" : "未設定"
    }
}
