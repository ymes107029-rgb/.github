import SwiftUI
import SwiftData
import DreamFinanceCore

struct WatchlistView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Watchlist.createdAt) private var lists: [Watchlist]
    @State private var selected: PersistentIdentifier?
    @State private var quotes: [String: Quote] = [:]
    @State private var errors: [String: String] = [:]
    @State private var showSearch = false
    @State private var showNewList = false
    @State private var newListName = ""
    @State private var editing: WatchItem?
    @State private var category = ""

    private var current: Watchlist? { lists.first { $0.persistentModelID == selected } ?? lists.first }

    private var groups: [(String, [WatchItem])] {
        Dictionary(grouping: current?.sortedItems ?? []) { $0.category.isEmpty ? "未分類" : $0.category }
            .sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        NavigationStack {
            List {
                if model.demoMode {
                    DemoBanner()
                    ForEach(DemoData.stocks) { row($0) }
                } else {
                    Picker("清單", selection: Binding(get: { current?.persistentModelID }, set: { selected = $0 })) {
                        ForEach(lists) { Text($0.name).tag(Optional($0.persistentModelID)) }
                    }
                    if current?.items.isEmpty ?? true {
                        ContentUnavailableView("尚無股票", systemImage: "star", description: Text("點右上角 ＋ 搜尋並加入股票"))
                    }
                    ForEach(groups, id: \.0) { name, items in
                        Section(name) {
                            ForEach(items) { item in
                                if let info = item.info {
                                    row(info)
                                        .swipeActions {
                                            Button("刪除", role: .destructive) { context.delete(item); try? context.save() }
                                            Button("分類") { category = item.category; editing = item }.tint(.blue)
                                        }
                                }
                            }
                        }
                    }
                }
            }
            .pageBackground()
            .navigationTitle("自選股")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("新增清單") { newListName = ""; showNewList = true }
                        if lists.count > 1, let current {
                            Button("刪除「\(current.name)」", role: .destructive) { context.delete(current); selected = nil; try? context.save() }
                        }
                        NavigationLink("價格提醒管理") { AlertsView() }
                    } label: { Image(systemName: "ellipsis.circle") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSearch = true } label: { Image(systemName: "plus") }.disabled(model.demoMode)
                }
            }
            .alert("新增清單", isPresented: $showNewList) {
                TextField("名稱", text: $newListName)
                Button("新增") {
                    let name = newListName.trimmingCharacters(in: .whitespaces)
                    if !name.isEmpty { context.insert(Watchlist(name: name)); try? context.save() }
                }
                Button("取消", role: .cancel) {}
            }
            .alert("股票分類", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
                TextField("例如：半導體、金融", text: $category)
                Button("儲存") { editing?.category = category.trimmingCharacters(in: .whitespaces); try? context.save() }
                Button("取消", role: .cancel) {}
            }
            .sheet(isPresented: $showSearch) { SearchView(list: current) }
            .refreshable { await load() }
            .task(id: "\(model.dataVersion)-\(current?.items.count ?? 0)-\(String(describing: current?.persistentModelID))") { await load() }
        }
    }

    private func row(_ info: StockInfo) -> some View {
        NavigationLink { StockDetailView(info: info) } label: {
            QuoteRow(info: info, quote: quotes[info.id], error: errors[info.id])
        }
    }

    private func load() async {
        let infos = model.demoMode ? DemoData.stocks : (current?.sortedItems.compactMap(\.info) ?? [])
        for info in infos {
            do { quotes[info.id] = try await model.service.quote(info.stock, name: info.name); errors[info.id] = nil }
            catch { errors[info.id] = error.localizedDescription }
        }
    }
}

struct SearchView: View {
    let list: Watchlist?
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var results: [StockInfo] = []
    @State private var message: String?
    @State private var searching = false

    var body: some View {
        NavigationStack {
            List {
                if searching { ProgressView() }
                if let message { ErrorText(message: message) }
                ForEach(results) { info in
                    let added = list?.items.contains { $0.stockID == info.id } ?? false
                    Button {
                        let item = WatchItem(info: info)
                        context.insert(item)
                        item.list = list
                        try? context.save()
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(info.name)
                                Text("\(info.stock.code)・\(info.stock.market.displayName)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: added ? "checkmark.circle.fill" : "plus.circle")
                        }
                    }
                    .disabled(added || list == nil)
                }
            }
            .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: "股票代號或名稱")
            .navigationTitle("搜尋股票")
            .toolbar { Button("完成") { dismiss() } }
            .task(id: text) {
                // 停止輸入後才查詢，節省 API 額度
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { return }
                searching = true
                defer { searching = false }
                message = nil
                do {
                    results = try await model.service.search(text)
                    if results.isEmpty && !text.isEmpty { message = "找不到符合的股票" }
                } catch { results = []; message = error.localizedDescription }
            }
        }
    }
}
