import Foundation
import SwiftUI
import DreamFinanceCore

/// App 與 Widget 共用。
enum SharedContainer {
    /// App Group 由建置設定 APP_GROUP_ID 經 Info.plist 帶入。
    static var groupID: String { Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? "" }
    static var directory: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) }
    static var snapshot: WidgetSnapshot? { directory.flatMap { WidgetSnapshot.load(from: $0) } }
}

extension Color {
    /// 紅漲綠跌。
    static func trend(_ change: Double?) -> Color {
        guard let change, change != 0 else { return .secondary }
        return change > 0 ? Color(red: 1.0, green: 0.32, blue: 0.34) : Color(red: 0.16, green: 0.76, blue: 0.48)
    }
    static let navy = Color(red: 0.04, green: 0.07, blue: 0.14)
    static let navyCard = Color(red: 0.09, green: 0.13, blue: 0.23)
}

extension Double {
    var priceText: String { formatted(.number.precision(.fractionLength(2))) }
    var signedText: String { (self > 0 ? "+" : "") + priceText }
}

func changeText(_ change: Double?, _ percent: Double?) -> String {
    guard let change else { return "—" }
    let arrow = change > 0 ? "▲" : change < 0 ? "▼" : ""
    return "\(arrow)\(abs(change).priceText)" + (percent.map { "（\($0.signedText)%）" } ?? "")
}
