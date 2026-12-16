# 四季守園人 Seasons Gardener

四季輪轉的「迷宮式」庭園塔防。用植物與刺籬在草地上排出迷宮，守護稻草人「阿穗」，抵擋害蟲大軍。
Godot 4.5（GDScript）製作，所有美術、音樂、音效都由程式產生。

## 特色
- **自己蓋迷宮**：植物與刺籬會擋路，害蟲永遠走最短路線；白色虛線即時顯示預測路線，不能把路完全堵死。
- **四季輪轉**：每隔幾波換季。春天植物成長快、夏天害蟲變快、秋天獎勵多、冬天**池塘結冰變成新道路**。
- **9 種植物**：刺籬、松果投手、仙人掌、霜鈴花、辣椒火炬、蜜蜂花（授粉加成）、蘑菇炮、捕蠅草、隱藏的月光曇花。
- **10 種害蟲**：飛行的夜蛾、鑽地的鼴鼠、破繭成蝶的毛毛蟲、會召喚手下的頭目蝗蟲王與月蝕蛾后。
- **成長**：植物升級 Lv1～3、擊倒累積經驗；過關得星星，在「溫室」強化 6 種天賦。
- **技能**：Q 澆水（攻速加倍）、W 稻草人吶喊（嚇停全體害蟲）。
- **隱藏內容**：三顆幽光種子、隱藏關卡「月下花園」與真結局、迷路的刺蝟、金色稻草人彩蛋。
- 主選單、3 個存檔欄位、每波自動存檔＋手動存檔、從存檔繼續關卡、設定（音量／全螢幕／傷害數字／路線顯示）、暫停、教學、圖鑑、結局。

## 操作
| 按鍵 | 功能 |
|---|---|
| 滑鼠左鍵 | 種植／選取植物／互動 |
| 滑鼠右鍵 | 取消 |
| 1～9 | 選擇植物 |
| Shift＋左鍵 | 連續種植 |
| 空白鍵 | 開始下一波（提早開始有花蜜獎勵） |
| F | 速度 ×1／×2／×3 |
| U ／ S（Delete） | 升級／移除選取的植物 |
| Q ／ W | 澆水／稻草人吶喊 |
| Esc ／ P | 暫停 |

## 資料夾
```
game5/
├─ project.godot, export_presets.cfg, icon.png, icon.ico
├─ scenes/main.tscn            進入點
├─ scripts/
│  ├─ main.gd                  所有選單畫面（標題、存檔、地圖、溫室、圖鑑、設定、名單、結局）
│  ├─ autoload/data.gd         植物、害蟲、季節、關卡地圖與波次、天賦
│  ├─ autoload/game.gd         存讀檔（.tmp→替換、.bak 備份、逐欄驗證）、設定、畫面切換
│  ├─ autoload/audio.gd        音樂淡入淡出、音效池
│  ├─ battle/sim.gd            戰鬥核心（無畫面也能執行）：尋路、波次、植物、害蟲、經濟
│  ├─ battle/battle.gd         戰鬥畫面：輸入、特效、教學、結算、自動存檔
│  ├─ battle/map_layer.gd      季節地圖繪製
│  ├─ battle/world_layer.gd    植物、害蟲、投射物、特效、季節粒子
│  ├─ battle/art.gd            所有角色的向量繪圖與動畫
│  └─ ui/                      HUD、暫停選單、設定、說明、按鈕與背景
├─ assets/audio/               程式產生的 24 個音效與 7 首音樂
├─ assets/fonts/               霞鶩文楷 TC 子集（SIL OFL）
├─ tests/                      自動測試、機器人玩家、截圖工具
└─ tools/                      gen_audio.py（音效音樂）、build_font.py（字型子集）
```

## 測試與匯出
```bash
godot --headless --path game5 res://tests/test_runner.tscn            # 完整測試（含機器人打完 7 關）
godot --headless --path game5 res://tests/test_runner.tscn -- --quick # 快速測試
godot --headless --path game5 res://tests/test_runner.tscn -- --balance # 平衡統計
godot --headless --path game5 --export-release "Windows Desktop" build/四季守園人.exe
```
新增中文字後要重跑 `python3 tools/build_font.py <完整 LXGWWenKaiTC-Regular.ttf>`。
