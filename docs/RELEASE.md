# 上架準備清單（第七階段）

對應企劃書第十四、十五章。✅ 表示程式碼已完成；☐ 表示需要你決定或操作。

## 需要你決定的事項（企劃書第十八章）

- ☐ APP 正式名稱。目前暫用「AI 智慧學習」（`lib/l10n/*.arb` 的 `appTitle`、Android `AndroidManifest.xml`、iOS `Info.plist`、`web/manifest.json`）。
- ☐ APP 圖示、啟動畫面、品牌標誌。定稿後可用 `flutter_launcher_icons`、`flutter_native_splash` 產生各尺寸。
- ☐ 應用程式 ID：目前是 `tw.edu.learning.ai_learning_app`，上架後無法更改，請換成你擁有的網域，例如 `com.你的網域.learning`。
- ☐ 最終 AI 供應商、每月預算與每人每日額度（見 DEVELOPMENT.md「費用估算」）。
- ☐ 完全免費或部分試用。程式目前沒有任何付費功能。
- ☐ 各年齡層的社群權限細節（例如國小是否開放私聊）。
- ☐ 營運者名稱與聯絡 Email：填入隱私權政策、服務條款與商店資料。

## 帳號與費用（需要你操作）

| 項目 | 費用 | 用途 |
| --- | --- | --- |
| Google Play 開發者帳號 | 一次 25 美元 | Android 上架 |
| Apple Developer Program | 每年 99 美元 | iOS 上架（需要 Mac 與 Xcode 打包） |
| Firebase（Blaze 方案） | 用多少付多少，有免費額度 | 登入、資料庫、Cloud Functions、推播 |
| Claude Console | 依用量 | AI 家教 |
| 網域與網站主機 | 依供應商 | 官方網站、隱私權政策網址 |

## 程式端完成項目

- ✅ 隱私權政策、服務條款、使用說明（APP 內「關於與說明」，繁中與英文，檔案在 `app/assets/legal/`）。**目前是草稿，上架前請律師審閱。**
- ✅ 刪除帳號（Apple 與 Google 規定 APP 內必須能刪除帳號）：個人資料 › 刪除帳號。
- ✅ 意見回報（APP 內客服管道），管理後台可查看。
- ✅ 通知中心與通知設定（每類可關閉、可設定提醒時間）。
- ✅ 開放原始碼授權頁。
- ✅ 社群檢舉、封鎖、管理員審核、家長控制。
- ✅ 測試：76 個 Flutter 測試、7 個 Cloud Functions 測試（`flutter test`、`cd functions && npm test`）。

## 上架前必做

1. 完成 DEVELOPMENT.md 的「連接 Firebase」，把所有 `Dev`/`Local` repository 換成 Firebase 版本，
   並移除「帳號身分（測試用）」切換（`profile_screen.dart` 的 `devRoleTile`、`AuthRepository.devSetRole`）。
2. 用 Firebase Emulator 測試 `firebase/firestore.rules`，部署規則與 Cloud Functions。
3. 推播：加入 `firebase_messaging`；每日提醒可用 `flutter_local_notifications` 依使用者設定的時間排程。
   通知類別已對應 `NotifyKind`（每日、考試、課程、社群、獎勵）。
4. Android 簽章：`keytool` 產生上傳金鑰，設定 `android/key.properties`（不要提交到 Git），
   `flutter build appbundle`。
5. iOS：在 Mac 上用 Xcode 設定 Team 與 Bundle ID，`flutter build ipa`。
6. 把隱私權政策放到公開網址（商店必填）。

## 商店審查重點（兒童使用者）

- **Google Play**：在「目標對象與內容」勾選包含 13 歲以下兒童時，APP 須符合「家庭政策」：
  不使用未經認證的廣告 SDK、隱私權政策需說明兒童資料、填寫「資料安全」表單
  （本 APP 收集：Email、暱稱、學習紀錄、使用者產生的內容、照片〔AI 提問〕；不分享給第三方做廣告；可要求刪除）。
- **Apple App Store**：若列入「兒童」分類，須遵守 Kids Category 規範（不可有第三方廣告與分析、
  外部連結需家長閘門）。也可不列入兒童分類，改以年齡分級 9+ 或 12+ 上架。
- 兩家都會檢查：AI 生成內容的安全措施、使用者產生內容的檢舉與封鎖（本 APP 已具備）、帳號刪除。

## 測試流程（企劃書 14.5）

1. 開發者自測：`flutter test`、網頁版、Android 模擬器。
2. 少量測試者：Google Play「內部測試」、Apple TestFlight。
3. 公開測試版：Google Play「開放測試」。
4. 收集意見（APP 內意見回報）→ 修正 → 再測試 → 正式上架。

## 商店介紹草稿

**簡短說明（80 字內）**：會教你、陪你練習的 AI 老師，加上課程、題庫和學習社群，全年齡都能免費學。

**完整說明**：

AI 智慧學習是給國小、國高中、大學生與成人的綜合學習 APP。

・AI 家教：打字或拍照提問，一步一步說明解法並教你驗算，依你的年級調整說明方式。
・課程與題庫：數學、語言、自然、社會、資訊、藝術與生活、專業知識七大領域，選擇、填充、問答題與錯題本。
・遊戲化學習：經驗值、等級、成就、每日簽到與挑戰、虛擬寵物和個人房間，全部靠學習取得，沒有付費抽獎。
・學習社群：討論區、筆記分享、學習小組，安全的好友系統與檢舉機制。
・家長與教師：家長可關心孩子的學習進度；老師可以製作課程、建立班級與指派作業。
・支援繁體中文、簡體中文、英文、日文、韓文，以及淺色與深色模式。
