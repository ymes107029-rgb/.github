import SwiftUI
import SwiftData
import DreamFinanceCore

@main
struct DreamFinanceApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Watchlist.self, WatchItem.self, AlertModel.self, SavedReport.self)
        } catch {
            fatalError("無法建立資料庫：\(error)")
        }
        Watchlist.seedIfNeeded(container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(model.theme.colorScheme)
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { Monitor.scheduleBackgroundRefresh(minutes: model.refreshMinutes) }
        }
        .backgroundTask(.appRefresh(Monitor.taskID)) {
            await Monitor.run(model: model, context: container.mainContext)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context

    var body: some View {
        TabView {
            HomeView().tabItem { Label("首頁", systemImage: "house.fill") }
            WatchlistView().tabItem { Label("自選股", systemImage: "star.fill") }
            AICenterView().tabItem { Label("AI 分析", systemImage: "sparkles") }
            NewsView().tabItem { Label("新聞", systemImage: "newspaper.fill") }
            SettingsView().tabItem { Label("設定", systemImage: "gearshape.fill") }
        }
        // 前景時依設定頻率執行監控
        .task(id: model.refreshMinutes) {
            while !Task.isCancelled {
                await Monitor.run(model: model, context: context)
                try? await Task.sleep(for: .seconds(model.refreshMinutes * 60))
            }
        }
    }
}
