import SwiftUI
import SwiftData
import DreamFinanceCore

struct AlertsView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var model
    @Query(sort: \AlertModel.createdAt, order: .reverse) private var alerts: [AlertModel]

    var body: some View {
        List {
            if !model.notificationsEnabled { ErrorText(message: "通知尚未開啟，請到「設定」開啟") }
            if alerts.isEmpty { Text("尚無提醒。在個股頁右上角鈴鐺新增。").foregroundStyle(.secondary) }
            ForEach(alerts) { alert in
                @Bindable var alert = alert
                Toggle(isOn: $alert.enabled) {
                    Text("\(alert.name)（\(StockID(id: alert.stockID)?.code ?? "")）")
                    if let kind = AlertKind(rawValue: alert.kindRaw) {
                        Text(kind.needsThreshold ? "\(kind.label)：\(alert.threshold.priceText)" : kind.label)
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { offsets in offsets.forEach { context.delete(alerts[$0]) }; try? context.save() }
            Text("提醒在 App 開啟時依更新頻率檢查；背景檢查時間由 iOS 決定，可能延遲數小時。台股使用收盤資料。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .pageBackground()
        .navigationTitle("提醒管理")
    }
}

struct AlertEditor: View {
    let info: StockInfo
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model
    @State private var kind = AlertKind.priceAbove
    @State private var value = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("條件", selection: $kind) { ForEach(AlertKind.allCases) { Text($0.label).tag($0) } }
                if kind.needsThreshold { TextField("數值", text: $value).keyboardType(.decimalPad) }
            }
            .navigationTitle("新增提醒：\(info.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") {
                        context.insert(AlertModel(info: info, kind: kind, threshold: Double(value) ?? 0))
                        try? context.save()
                        Task {
                            if await Monitor.requestPermission() { model.notificationsEnabled = true }
                            dismiss()
                        }
                    }
                    .disabled(kind.needsThreshold && (Double(value) ?? 0) <= 0)
                }
            }
        }
    }
}
