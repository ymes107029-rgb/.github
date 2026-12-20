# 百鬼斬 Hundred Oni Slash

像素風 Roguelite 割草生存動作遊戲（Godot 4.5.1、GDScript、Windows、鍵盤滑鼠、全繁體中文介面）。

百鬼夜行降臨，扮演見習忍者在 8 分鐘內擋下成群妖怪：武器自動攻擊，玩家負責走位、撿經驗寶石、每次升級從卡片中挑一項強化，武器滿級搭配對應道具可在寶箱中進化，最後迎戰首領。

**獨有玩法「百鬼夜行」**：打倒的妖怪會留下妖魂，撿起即可收服成夥伴，排成發光的遊行隊伍跟在身後；3 隻同種妖怪合體成金色大妖（攻擊 3.5 倍）；按 R 號令全隊朝瞄準方向「百鬼突擊」（2.5 倍傷害，冷卻 14 秒）。

![截圖](docs/shots/03_forest_battle.png)
![百鬼突擊](docs/shots/18_parade_charge.png)
![無限城](docs/shots/21_infinite_castle.png)
![鬼神化](docs/shots/23_oni_rage.png)
![妖怪大潮](docs/shots/24_horde.png)

**v1.8**：新增 6 名角色（爆丸、鴉丸、月姬、夜叉、鐵之介、晴明），各有專屬特性與奧義，以成就解鎖。

![新角色](docs/shots/27_new_chars.png)

**v1.7**：升級卡片標出推薦、可開啟自動升級、閃光開關、特效每幀預算（大量擊殺更流暢）。

**v1.6**：每 45 秒「妖怪大潮」、奧義改為全螢幕清場、鬼神化投射物 +2 並自動放「鬼神斬」、進化共鳴（每把進化武器全傷害 +10%）、每 100 連斬「連斬爆發」。

**v1.5 爽快系統**：擊殺累積「殺氣」，集滿自動「鬼神化」10 秒（傷害 ×1.5、冷卻 -40%、擊殺連鎖爆炸）；1 秒內大量擊殺觸發「多重斬殺」大字；衝刺會斬飛路徑上的妖怪；被打倒的妖怪會被打飛、地面留下妖氣痕跡。

武器數值與效果的完整說明見 [武器詳細解說.txt](武器詳細解說.txt)。

## 內容
- 百鬼夜行：妖魂收服、夥伴隊伍（上限 8，商店可擴到 12）、三合一大妖合體、R 鍵百鬼突擊
- 14 名角色（含隱藏角色）、14 種武器＋14 種進化、13 種被動道具（含 4 種保命道具）、11 項永久強化商店，所有等級無上限
- 5 個戰場（含隱藏戰場「鬼之城」與無盡的「無限城」），每關 2 隻中頭目＋首領；12 種首領（多種招式、半血暴走、環爆）
- 殺氣與鬼神化、多重斬殺、衝刺斬、屍體飛散、妖怪大潮、全螢幕奧義、進化共鳴、連斬爆發
- 無盡模式、修羅難度、連斬獎勵
- 精英怪、包圍圈、妖怪大遊行、鬼火雨、金浣熊、神社祈願、可破壞物件、雪女之淚、秘卷收集
- 劇情對話、教學、圖鑑（含進化配方）、27 項成就、設定（音量／全螢幕／震動／傷害數字／自動瞄準）、暫停、存讀檔（含中途存檔）、結算畫面

## 操作
| 動作 | 按鍵 |
|---|---|
| 移動 | WASD／方向鍵／按住滑鼠左鍵 |
| 衝刺斬（無敵＋斬飛） | 空白鍵／Shift／滑鼠右鍵 |
| 奧義 | Q／E／滑鼠中鍵 |
| 百鬼突擊 | R／F |
| 選升級 | 1～4／滑鼠 |
| 暫停 | Esc／P |
| 全螢幕 | F11 |

## 結構
- `scripts/autoload/`：`db.gd`（所有資料表）、`game.gd`（設定、存檔、場景切換）、`audio.gd`（音效池與音樂淡入淡出）
- `scripts/run/`：一局遊戲（`run.gd` 總控、`enemy.gd`／`boss.gd`、`weapons.gd`、`proj.gd`、`pickup.gd`、`world_gen.gd` 地圖生成、`fx.gd` 特效、`hud.gd`、`ally.gd` 妖怪夥伴）
- `scripts/ui/`：標題、選角、商店、圖鑑、說明、升級、寶箱、暫停、設定、結算、劇情對話框
- `shaders/`：後製（暗角、受傷、低血、色差、霜凍、閃光）、描邊、草木搖曳
- `tests/`：`test_runner.tscn`（484 項自動測試）、`soak.tscn`（全角色×全關卡長時間自動遊玩）、`balance.tscn`（AI 不無敵試玩）、`screenshot.tscn`（截圖）、`perf.tscn`（效能）

## 測試
```
godot --headless --path game8 --fixed-fps 60 res://tests/test_runner.tscn
xvfb-run godot --path game8 --rendering-driver opengl3 --resolution 1280x720 res://tests/screenshot.tscn -- all
```

## 匯出
`export_presets.cfg` 已設定 Windows Desktop（內嵌 pck）：
```
godot --headless --path game8 --export-release "Windows Desktop" 百鬼斬.exe
```

## 素材授權
- 美術、音樂、音效：[Ninja Adventure Asset Pack](https://pixel-boy.itch.io/ninja-adventure-asset-pack)（Pixel-boy & AAA，CC0），見 `assets/na/LICENSE.txt`
- 字型：[俐方體11號 Cubic 11](https://github.com/ACh-K/Cubic-11)（ACh-K），見 `assets/font/Cubic11_LICENSE.txt`
- 經驗寶石圖示、著色器、程式碼為本專案自製
