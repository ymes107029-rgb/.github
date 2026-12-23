# Dream Finance

iPhone 台股／美股分析 APP（SwiftUI、Swift Charts、SwiftData、WidgetKit，iOS 17 以上）。
本 APP 只整理資料，不提供投資建議。

## 文件
- [API 設定](docs/API.md)
- [在 iPhone 上安裝與建置](docs/INSTALL.md)
- [開發紀錄與目前限制](docs/DEVLOG.md)

## 專案結構
| 路徑 | 內容 |
|---|---|
| `DreamFinance.xcodeproj` | Xcode 16 專案（App ＋ Widget） |
| `App/` | 介面、資料庫、提醒與背景更新 |
| `Widget/` | 主畫面與鎖定畫面小工具 |
| `Shared/` | App 與 Widget 共用程式 |
| `Core/` | 資料來源、快取限流、技術指標、分析引擎（Swift Package，含測試） |
| `Config/` | Info.plist 與權限設定 |
| `web/` | 網頁版（手機瀏覽器用，資料走 FinMind／Finnhub）；測試：`node --test core.test.mjs` |

## 測試
    swift test --package-path Core
推送到 GitHub 後，`.github/workflows/dream-finance.yml` 會在 macOS 上執行測試、編譯並於模擬器啟動。
