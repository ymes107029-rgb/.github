# 開發說明（Development Guide）

對應企劃書 v1.0 的第十六章「開發階段與執行順序」。

## 目前進度

| 階段 | 內容 | 狀態 |
| --- | --- | --- |
| 1 開發環境 | Flutter 專案、Git | ✅ 完成（`app/`） |
| 2 APP 基礎 | 首頁、五大底部導覽、登入／註冊、淺色／深色主題、五種語言 | ✅ 介面完成；Firebase 尚待連接 |
| 3 核心學習 | 課程、教材、題庫、考試、學習紀錄 | ✅ 本機版完成：5 門初始課程、選擇／填充／問答題、成績、錯題本、考試紀錄；尚待搬到 Firestore |
| 4 AI 家教 | AI 聊天、拍照、語音、出題 | ✅ 文字＋拍照提問、問答題 AI 批改、錯題問 AI、依學習階段調整；後端已寫好待部署。語音、AI 出題尚未做 |
| 5 遊戲化 | 經驗值、金幣鑽石、成就、寵物、商城 | ✅ 本機版完成：等級、簽到與連續紀錄、每日／每週挑戰、9 個成就、19 件商品、寵物與個人房間；排行榜待連線；獎勵發放需移到 Cloud Functions |
| 6 社群與管理 | 好友、討論區、教師、管理員、檢舉 | — |
| 7 完善與發布 | 測試、上架 | — |

## 本機執行

需要 Flutter 3.50 以上（Dart 3.14）。

```bash
cd app
flutter pub get
flutter gen-l10n      # 由 lib/l10n/*.arb 產生多語系程式碼
flutter test          # 執行測試
flutter run           # 在模擬器或手機上執行
```

> Flutter 3.50 起 Material 元件改由 `material_ui` 套件提供，所以程式碼使用
> `import 'package:material_ui/material_ui.dart';`。

## 專案結構

```
app/lib/
  main.dart                 進入點
  app.dart                  MaterialApp：主題、語言、登入切換
  core/settings/            主題模式與語言設定（存在裝置上）
  core/theme/               柔和療癒風配色
  features/auth/            登入、註冊（AuthRepository 介面）
  features/shell/           底部五大導覽
  core/app_scope.dart       讓各頁面取得設定、登入、學習進度
  features/learning/        課程與題目模型、計分、學習紀錄（Repository 介面）
  features/courses/         領域 → 課程列表 → 課程 → 單元
  features/quiz/            小考、成績、錯題本、考試紀錄
  features/game/            經驗值、等級、金幣鑽石、挑戰、成就、商品、寵物、房間
  features/home|tutor|shop|profile/
  l10n/app_*.arb            繁中（app_zh）、簡中（app_zh_Hans）、英、日、韓
app/assets/content/courses.json  初始教材與題庫
firebase/firestore.rules    Firestore 安全規則草稿
functions/                  Cloud Functions（TypeScript）：AI 家教代理與批改
firebase.json               Firebase 部署設定
```

## 連接 Firebase（第二階段剩餘工作）

目前登入使用 `DevAuthRepository`：只在本機保存登入者的暱稱與 email，**不保存密碼**，
接受任何格式正確的帳密，僅供開發使用，不可上架。

1. 在 Firebase Console 建立專案，啟用 Authentication（Email、Google、Apple）。
2. 安裝 FlutterFire CLI 並在 `app/` 執行 `flutterfire configure`。
3. 加入 `firebase_core`、`firebase_auth`，實作 `FirebaseAuthRepository implements AuthRepository`，
   並在 `main.dart` 取代 `DevAuthRepository`。
4. 以 Firebase Emulator 測試 `firebase/firestore.rules` 後再部署。

## 安全原則（企劃書 12.3、17）

- AI API 金鑰只放在 Cloud Functions，APP 透過後端呼叫，不可寫進 APP 程式碼。
- 金幣、鑽石、經驗值只能由 Cloud Functions 寫入（規則草稿中 `wallets` 禁止用戶端寫入）。
- 使用者不能修改自己的 `role`。
- 學習紀錄、錯題、AI 對話只有本人能讀寫。

## 教材與題庫格式

初始內容在 `app/assets/content/courses.json`，每門課程包含：

- `domain`：`math`、`language`、`science`、`social`、`it`、`arts`、`professional`
- `level`：`elementary`（國小）、`junior`（國中）、`senior`（高中）、`adult`（成人）
- `lessons`：單元，內文以空行分段，`## ` 開頭為小標題
- `quiz`：題目，`type` 為
  - `single` 選擇題：`options`、`answer`（正確選項的索引，從 0 開始）
  - `fill` 填充題：`answers`（可接受的答案；比對時忽略空白、大小寫與全形半形）
  - `short` 問答題：`reference` 參考答案，目前由學習者自行對照，第四階段改由 AI 批改

`test/learning_test.dart` 會自動檢查每題都有正確答案、選項索引在範圍內、ID 不重複。
依企劃書第九章，新增教材正式上線前仍需人工審核內容正確性。

學習紀錄目前存在裝置上、依使用者分開（`LocalLearningRecordRepository`），
連上 Firebase 後改存 `users/{uid}/progress`。答錯的題目會自動進入錯題本，之後答對就會移出。

## 遊戲化規則（第五階段）

數值集中在 `app/lib/features/game/game_models.dart` 的 `Rewards`，方便調整。

| 行為 | 獎勵 |
| --- | --- |
| 完成單元（每個單元只算一次） | 10 經驗值、5 金幣 |
| 小考（同一門課每天只有第一次給獎勵，防止刷分） | 每題答對 2 經驗值、2 金幣；滿分再加 10／10 |
| 每日簽到 | 5 經驗值、10 金幣，連續簽到每天多 2 金幣（最多到第 7 天） |
| 每日挑戰：1 個單元＋1 次小考 | 10 經驗值、20 金幣 |
| 每週挑戰：5 個單元 | 5 鑽石 |
| 升級 | 每升一級 2 鑽石 |
| 成就（9 個） | 1–5 鑽石 |

- 升級所需經驗值逐級增加：Lv2 100、Lv3 250、Lv4 450……
- 鑽石只能從成就、挑戰、升級取得；**沒有任何付費管道**，商品全部是裝飾，不影響學習或考試。
- 寵物會隨等級從蛋長大；今天有學習會開心，超過一天沒學習會想睡覺。

**安全提醒**：目前金幣、鑽石存在裝置上，只適合開發。正式版必須改由 Cloud Functions 發放與扣除，
APP 只能讀取（`firestore.rules` 的 `wallets` 已禁止用戶端寫入）。

## AI 家教（第四階段）

### 架構

```
APP ──(Firebase 登入憑證＋App Check)──▶ Cloud Functions ──(API 金鑰)──▶ Claude API
```

- **API 金鑰只存在後端的 Secret Manager**，APP 裡完全沒有金鑰（企劃書 12.3）。
- `tutorChat`：文字＋照片提問。`gradeShortAnswer`：問答題 AI 批改（回傳是否答對＋講評）。
- 每次呼叫都會：檢查登入、檢查 App Check、驗證輸入（每則最多 4000 字、最多 20 則對話、照片約 5 MB）、
  扣每日額度（預設每人每天 30 次，可調 `AI_DAILY_LIMIT`）。
- 系統提示依「學習階段」（個人資料頁可設定，預設國小）調整用語，並遵守企劃書 4.3 的安全規則：
  步驟說明＋驗算方式、不確定時明說、不索取個資、適齡回答、遇到危機引導找可信任的大人。
- 記錄只存次數與大小，**不記錄對話內容**。
- 模型預設 `claude-opus-5-5`（可用參數 `TUTOR_MODEL` 更換），並啟用伺服器端備援：模型婉拒時自動改由建議的備援模型回答。

### 離線模式

沒有設定後端時，APP 會使用 `OfflineTutorService`：用關鍵字比對教材，推薦最相關的單元，問答題改為自行對照參考答案。

### 部署步驟（需要你操作）

1. 建立 Firebase 專案並升級為 Blaze 方案（Cloud Functions 需要；仍有免費額度）。
2. 到 Claude Console（platform.claude.com）建立 API 金鑰，設定每月花費上限。
3. ```bash
   npm install -g firebase-tools
   firebase login
   firebase use --add                         # 選擇你的專案
   firebase functions:secrets:set ANTHROPIC_API_KEY
   cd functions && npm install && npm test && cd ..
   firebase deploy --only functions,firestore:rules
   ```
4. APP 接上 Firebase Authentication 與 App Check（`AuthRepository.idToken()` 改回傳 Firebase ID token），
   再以端點執行：
   `flutter run --dart-define=TUTOR_ENDPOINT=https://asia-east1-<專案ID>.cloudfunctions.net`

### 費用估算

`claude-opus-5-5` 價格為每百萬輸入 token 4 美元、輸出 20 美元。一次一般提問約 1,500 輸入＋800 輸出 token，
約 0.022 美元；系統提示有快取，重複部分更便宜。每人每天 30 次上限下，單人每日最多約 0.66 美元。
若預算有限，可把 `TUTOR_MODEL` 改成較便宜的模型（例如 `claude-haiku-5-5`）或降低 `AI_DAILY_LIMIT`，這部分由你決定。

## 下一步建議

1. 決定 Firebase 專案並完成上方「連接 Firebase」。
2. 把課程、學習紀錄搬到 Firestore，並增加課程收藏與評價。
3. 部署 Cloud Functions，實測繁體中文回答品質與費用後，調整模型與每日額度。
4. 第四階段剩餘：語音問答（語音轉文字、文字轉語音）、AI 依弱項出題。
