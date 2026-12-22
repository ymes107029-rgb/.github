# 在 iPhone 上安裝

需要：一台 Mac（macOS 14.5 以上）、Xcode 16 以上、iPhone（iOS 17 以上）、Apple ID。

1. 下載此儲存庫，開啟 `DreamFinance/DreamFinance.xcodeproj`。
2. 專案（不是 Target）→ Build Settings → 把 `BUNDLE_PREFIX` 改成您自己的字串，例如 `com.yourname.dreamfinance`。
3. `DreamFinance` 與 `DreamFinanceWidget` 兩個 Target → Signing & Capabilities → Team 選您的 Apple ID。
   兩者的 App Groups 需勾選同一個 `group.<BUNDLE_PREFIX>.app`。
4. iPhone 用線接上 Mac；手機開啟「設定 → 隱私權與安全性 → 開發者模式」。
5. Xcode 上方選擇您的 iPhone，按 ▶︎。
6. 首次啟動若顯示未受信任：手機「設定 → 一般 → VPN 與裝置管理」信任您的開發者憑證。
7. 加入小工具：長按主畫面 → ＋ → Dream Finance。請先開啟一次 APP 讓小工具取得資料。

免費 Apple ID 的簽署 7 天後到期，需重新執行一次；上架或 TestFlight 需付費的 Apple Developer Program。
若改了 `BUNDLE_PREFIX`，背景工作識別碼 `com.dreamfinance.refresh` 不必更改。

目前沒有 Mac 就無法安裝到 iPhone（Windows 上的 VS Code 無法簽署或安裝 iOS APP）。
