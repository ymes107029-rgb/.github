import Foundation
import SwiftData
import UserNotifications
import BackgroundTasks
import WidgetKit
import DreamFinanceCore

/// 監控價格條件、更新 Widget、產生定期報告。
/// iOS 背景執行時間由系統決定，提醒可能延遲，不保證即時。
@MainActor
enum Monitor {
    nonisolated static let taskID = "com.dreamfinance.refresh"
    private static var running = false

    static func scheduleBackgroundRefresh(minutes: Int) {
        let request = BGAppRefreshTaskRequest(identifier: taskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: Double(minutes) * 60)
        try? BGTaskScheduler.shared.submit(request)
    }

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func run(model: AppModel, context: ModelContext) async {
        guard !running else { return }
        running = true
        defer { running = false }
        await checkAlerts(model: model, context: context)
        await updateWidget(model: model, context: context)
        if model.autoReports { generateDueReports(context: context, datasets: await datasets(model: model, context: context)) }
    }

    private static func checkAlerts(model: AppModel, context: ModelContext) async {
        guard model.notificationsEnabled else { return }
        let alerts = ((try? context.fetch(FetchDescriptor<AlertModel>())) ?? []).filter(\.enabled)
        for alert in alerts {
            guard let rule = alert.rule else { continue }
            var quote: Quote?
            var average: Double?
            var news: [NewsItem] = []
            if rule.kind == .majorNews {
                news = (try? await model.service.news(rule.stock)) ?? []
            } else {
                quote = try? await model.service.quote(rule.stock, name: alert.name)
                if quote?.isStale == true { continue }
                if rule.kind == .volumeRatio, let candles = try? await model.service.history(rule.stock, days: 45) {
                    // 均量不含當天
                    let previous = candles.filter { $0.date.dayString(in: rule.stock.market) != quote?.asOf.dayString(in: rule.stock.market) }.suffix(20)
                    if previous.count == 20 { average = previous.map(\.volume).reduce(0, +) / 20 }
                }
            }
            guard let trigger = AlertEvaluator.evaluate(rule, quote: quote, averageVolume: average, news: news, since: alert.createdAt),
                  trigger.dedupeKey != alert.lastKey else { continue }
            let content = UNMutableNotificationContent()
            content.title = trigger.title
            content.body = trigger.body
            content.sound = .default
            do {
                try await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: trigger.dedupeKey, content: content, trigger: nil))
                alert.lastKey = trigger.dedupeKey
            } catch {}
        }
        try? context.save()
    }

    static func watchedStocks(model: AppModel, context: ModelContext) -> [StockInfo] {
        if model.demoMode { return DemoData.stocks }
        let lists = (try? context.fetch(FetchDescriptor<Watchlist>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        var seen = Set<String>()
        return lists.flatMap(\.sortedItems).compactMap(\.info).filter { seen.insert($0.id).inserted }
    }

    private static func updateWidget(model: AppModel, context: ModelContext) async {
        guard let directory = SharedContainer.directory else { return }
        var quotes: [Quote] = []
        for info in watchedStocks(model: model, context: context).prefix(8) {
            if var quote = try? await model.service.quote(info.stock, name: info.name) {
                quote.name = info.name
                quotes.append(quote)
            }
        }
        var indices: [MarketIndex] = []
        if !model.demoMode {
            if model.showTaiwan { indices += (try? await model.service.taiwan.indices().prefix(2)) ?? [] }
            if model.showUS { indices += (try? await model.service.usIndices()) ?? [] }
        }
        try? WidgetSnapshot(quotes: quotes, indices: indices, updatedAt: .now).save(to: directory)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func datasets(model: AppModel, context: ModelContext) async -> [StockDataset] {
        let due = dueKinds(context: context)
        guard !due.isEmpty, !model.demoMode else { return [] }
        var out: [StockDataset] = []
        for info in watchedStocks(model: model, context: context).prefix(5) {
            out.append(await model.service.dataset(info))
        }
        return out
    }

    private static func dueKinds(context: ModelContext) -> [ReportKind] {
        let saved = (try? context.fetch(FetchDescriptor<SavedReport>())) ?? []
        let calendar = Calendar.current
        return [(ReportKind.daily, Calendar.Component.day), (.weekly, .weekOfYear), (.monthly, .month)].compactMap { kind, unit in
            saved.contains { $0.kindRaw == kind.rawValue && calendar.isDate($0.createdAt, equalTo: .now, toGranularity: unit) } ? nil : kind
        }
    }

    private static func generateDueReports(context: ModelContext, datasets: [StockDataset]) {
        // 完全取不到資料時不建立空報告
        guard datasets.contains(where: { !$0.candles.isEmpty }) else { return }
        for kind in dueKinds(context: context) {
            let body = ReportEngine.report(kind, datasets: datasets)
            context.insert(SavedReport(kind: kind, title: "\(kind.label)（自動）", body: body, engine: "內建規則分析"))
        }
        try? context.save()
    }
}
