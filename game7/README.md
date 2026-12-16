# 日晷之影 Shadow of the Sundial

> 影子小影只能走在陰影裡。撥動日晷，讓太陽替你鋪路。

Godot 4.5（GDScript）製作的 2D 回合制解謎遊戲。Windows、鍵盤滑鼠、全繁體中文介面。
企劃、程式、關卡、美術、音樂、音效全部由 Claude 以程式產生，沒有使用任何外部素材（字型除外，見下方授權）。

![主選單](docs/menu.jpg)
![第一章](docs/play_1-6.jpg)
![月下庭園](docs/play_5-3.jpg)

## 玩法

- 小影是一道影子，**只能站在陰影格**。日照格會把它曬散，所以任何會讓它曝曬的動作都會被拒絕（不會死，可以放心嘗試）。
- **撥動日晷（Q／E）**：太陽從東（清晨）移到西（黃昏），所有影子的方向與長度跟著改變。
  - 清晨朝西、上午朝西北、正午朝北、午後朝東北、黃昏朝東。
  - 影子長度 = 物體高度 + 時刻加成（清晨／黃昏 +2、上午／午後 +1、正午 +0）。矮籬 1、石牆 2、高塔 3、木箱與燈籠 1。
  - 撥日晷時，小影腳下那一格也必須仍在陰影裡。
- 走到紫色的**月門**過關。

每章加入一種新機關：

| 章節 | 新機關 |
|---|---|
| 第一章 晨光庭院 | 日晷、矮籬、石牆、高塔 |
| 第二章 熙攘市集 | 可推的木箱（自己就是影子來源）、水池（推木箱進去填成路） |
| 第三章 燈火古廟 | 燈籠（照亮周圍 8 格，影子擋不住）、石踏板（全部壓住時燈籠熄滅） |
| 第四章 螢火鐘樓 | 螢火蟲（隨你的每個動作移動一格，撞到東西回頭，照亮十字範圍）、原地等待 |
| 隱藏 月下庭園 | 月光下的綜合試煉（集齊 24 枚日輪碎片後開啟，通關看真結局） |
| 隱藏 晷心 | 標題畫面的彩蛋關 |

## 操作

| 動作 | 鍵盤 | 滑鼠 |
|---|---|---|
| 移動 | WASD／方向鍵（按住可連續移動） | 左鍵點格子（自動沿陰影走過去） |
| 撥動日晷 | Q（往回）／E（往前） | 滾輪，或點右上角時間軸左右半邊 |
| 預覽前後時刻的影子 | 按住 Shift（藍框＝前一刻、橘框＝下一刻） | |
| 原地等待 | 空白鍵 | |
| 撤銷／重來 | Z 或 Backspace／R | 右鍵撤銷 |
| 提示 | H（消耗一點靈光，已過關的關卡免費） | 下方「提示」按鈕 |
| 暫停 | Esc／P | 下方「暫停」按鈕 |
| 全螢幕 | F11 | 設定選單 |

## 系統

- **主選單**：開始遊戲、操作說明（5 頁圖文）、設定、製作資訊、離開。
- **存檔**：3 個存檔槽，可繼續、重新開始、刪除。每次過關自動存檔；暫停選單「儲存並離開」會連同關卡中途進度一起存（下次從同一步繼續）。存檔寫入採「暫存檔→替換」，並保留 `.bak`，主存檔損毀時自動讀備份。
- **設定**：主音量、音樂、音效、動畫速度、全螢幕、高對比陰影、是否顯示關卡提示文字（存在 `user://settings.cfg`）。
- **成長與獎勵**：
  - ★ 星星：步數越少星星越多（目標步數是求解器算出的最少步數；在目標 +2 步內三顆星）。
  - ◆ 靈光：提示點數，開局 3 點；每關第一次拿到三顆星 +1。
  - ☀ 日輪碎片：第 1～4 章每關一枚，通常要繞路才拿得到；集齊 24 枚開啟隱藏章節。
  - 衣櫥：草帽（10★）、紅圍巾（25★）、小燈籠（45★）、貓耳（找到 4 隻墨貓）、月冠（看完真結局）、星斗篷（全部三星）。
- **隱藏內容**：月下庭園＋真結局、4 隻會說話的墨貓（撞牠一下）、標題畫面日晷彩蛋（點晷針 5 次）→ 隱藏關「晷心」。
- **劇情**：序章與每章開頭的插圖劇情卡、一般結局（第四章後）與真結局（月下庭園後），結束畫面顯示統計並可繼續挑戰。

## 資料夾說明

```
game7/
├─ project.godot            專案設定（輸入對應、自動載入、字型）
├─ export_presets.cfg       Windows 匯出設定（單一 EXE，內嵌資源）
├─ icon.png / icon.ico      程式繪製的圖示
├─ scenes/                  場景（boot、menu、levels、play、ending）
├─ scripts/
│  ├─ autoload/game.gd      存檔槽、設定、進度、解鎖、場景切換
│  ├─ autoload/audio.gd     音樂交叉淡入與音效池
│  ├─ core/puzzle.gd        規則核心＋BFS 提示求解器＋滑鼠尋路
│  ├─ core/levels.gd        29 關資料（由 tools/build_levels.py 產生）
│  ├─ core/story.gd         劇情文字
│  ├─ play/board.gd         棋盤、光影、角色、特效（全部 _draw 即時繪製）
│  ├─ play/play.gd          遊玩流程、輸入、撤銷、提示、結算、暫停
│  ├─ play/sundial.gd       日晷時間軸
│  └─ ui/                   主選單、選關／衣櫥、設定、說明、劇情卡、結局
├─ assets/
│  ├─ fonts/                霞鶩文楷 TC 子集（OFL 授權）
│  └─ audio/                程式合成的 9 首音樂與 19 個音效
├─ tests/                   自動測試與截圖工具（不會打包進 EXE）
├─ tools/                   素材與關卡產生工具（Python）
└─ docs/                    說明用截圖
```

## 關卡是怎麼做的

1. `tools/shadow.py`：Python 版規則引擎＋BFS 求解器（與 `puzzle.gd` 規則逐條相同）。
2. `tools/gen_levels.py`：依章節設定隨機擺放物件 → 求解 → 篩掉「不撥日晷也能過」「沒用到該章機關」的關卡 → 逐一刪除不影響解法的物件，讓關卡乾淨 → 依難度評分。候選結果存在 `tools/candidates/`。
3. `tools/build_levels.py`：加入手工教學關，挑選難度遞增的關卡，放置日輪碎片（選要繞路的位置）與墨貓，算出最少步數，輸出 `scripts/core/levels.gd` 與測試用的 `tests/solutions.json`。

## 開發指令

```bash
# 自動測試（29 關解法逐步比對 Python 結果、提示求解器、存讀檔、所有畫面）
godot --headless --path game7 res://tests/test_runner.tscn
# 截圖（需要 xvfb）
xvfb-run godot --rendering-driver opengl3 --path game7 res://tests/screenshot.tscn -- /tmp/shots
# 重新產生素材
python3 tools/gen_audio.py        # 音樂與音效（numpy、ffmpeg）
python3 tools/gen_icon.py         # 圖示（Pillow）
python3 tools/build_levels.py     # 關卡（使用 tools/candidates/ 的候選）
python3 tools/build_font.py <LXGWWenKaiTC-Regular.ttf>   # 新增中文字後要重跑
# 匯出 Windows
godot --headless --path game7 --export-release "Windows Desktop" build/windows/SundialShadow.exe
```

## 授權

- 字型：霞鶩文楷 TC（LXGW WenKai TC），SIL Open Font License 1.1，見 `assets/fonts/OFL.txt`。
- 其餘程式與素材由 Claude 為本專案製作。
