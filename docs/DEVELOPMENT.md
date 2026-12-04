# 開發說明（Development Guide）

對應企劃書 v1.0 的第十六章「開發階段與執行順序」。

## 目前進度

| 階段 | 內容 | 狀態 |
| --- | --- | --- |
| 1 開發環境 | Flutter 專案、Git | ✅ 完成（`app/`） |
| 2 APP 基礎 | 首頁、五大底部導覽、登入／註冊、淺色／深色主題、五種語言 | ✅ 介面完成；Firebase 尚待連接 |
| 3 核心學習 | 課程、教材、題庫、考試、學習紀錄 | ✅ 本機版完成：5 門初始課程、選擇／填充／問答題、成績、錯題本、考試紀錄；尚待搬到 Firestore |
| 4 AI 家教 | AI 聊天、拍照、語音、出題 | ⏳ 已有聊天介面，尚未串接 AI |
| 5 遊戲化 | 經驗值、金幣鑽石、成就、寵物、商城 | ⏳ 已有商城頁骨架 |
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
  features/home|tutor|shop|profile/
  l10n/app_*.arb            繁中（app_zh）、簡中（app_zh_Hans）、英、日、韓
app/assets/content/courses.json  初始教材與題庫
firebase/firestore.rules    Firestore 安全規則草稿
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

## 下一步建議

1. 決定 Firebase 專案並完成上方「連接 Firebase」。
2. 把課程、學習紀錄搬到 Firestore，並增加課程收藏與評價。
3. 第四階段前：比較 AI 供應商（繁中品質、價格、隱私），並設定每人每日 AI 使用額度。
