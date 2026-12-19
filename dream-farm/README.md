# DREAM FARM 夢幻農場

使用 **Godot 4.4（GDScript）** 製作的 2D 像素風農場模擬遊戲。單人、Windows、繁體中文介面、鍵盤＋滑鼠操作。
所有美術與音效皆由 `tools/` 內的 Python 程式原創生成（無外部素材）。

## 執行方式
- **玩家**：執行 `build/DreamFarm.exe`（需先依下方「匯出」產生；單一檔案，內嵌資源）。
- **開發**：用 Godot 4.4.x 開啟本資料夾（`project.godot`），按 F5。

## 操作
| 按鍵 | 功能 | 按鍵 | 功能 |
|---|---|---|---|
| WASD／方向鍵 | 移動（Shift 跑步） | I | 背包 |
| E／滑鼠右鍵 | 互動 | J | 任務與成就 |
| 空白鍵／滑鼠左鍵 | 使用工具 | M | 地圖 |
| 1–0 | 快捷列 | B | 建造／裝飾 |
| Q | 收藏物品 | L | 動物 |
| R | 旋轉（水平翻轉） | K | 圖鑑 |
| X | 收回裝飾 | C | 料理 |
| F | 農場概況 | F1 | 說明 |
| Esc | 暫停選單 | F12 | 截圖 |

## 專案結構
```
assets/    生成的圖片與音效（tiles, characters, animals, plants, items, buildings, furniture, ui, audio）
data/      JSON 資料（作物、魚、物品、任務、NPC、商店、食譜、世界地圖）
scenes/    主場景
scripts/   systems（Data/Game/Time/Weather/Audio/Save）、inventory、farming、animals、npc、quests、
           shops、buildings、fishing、cooking、world、player、ui
tests/     自動化測試與截圖腳本（results.md 為最新測試報告）
tools/     素材／資料生成器與腳本
build/     匯出輸出（exe 不納入版控）
```

## 重新生成素材與資料
```
python3 tools/build_all.py        # 需要 Python 3、Pillow、numpy、ffmpeg
```

## 測試
```
bash tools/run_tests.sh           # 於 xvfb 下執行 29 項測試，結果寫入 tests/results.md
bash tools/shot.sh out.png x y 季節 小時 天氣   # 單張畫面截圖
```

## 匯出 Windows 版
```
godot --headless --path . --export-release "Windows Desktop" build/DreamFarm.exe
```
需安裝 Godot 4.4.1 匯出樣板。

## 已知限制（誠實說明）
- 家具「旋轉」為水平翻轉，非四向旋轉。
- 動物僅有左／右兩向圖。
- 同類型作物共用繪製函式，以顏色／細節區分。
- 無溫室，冬季可種植物有限。
- 部分 NPC 共用住所場景（花店、奶奶家）。
- 匯出環境無 rcedit，exe 未嵌入自訂圖示與版本資訊（視窗內圖示正常）。
- 匯出的 exe 在 Linux 容器內僅驗證到「資源包可載入並啟動」，未在實際 Windows 機器上執行。
- 測試於軟體渲染（無 GPU）環境進行，效能數據僅供參考。
