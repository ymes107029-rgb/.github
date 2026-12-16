# 燈下黑 UNDER THE LAMP

Godot 4.5（GDScript）製作的 **3D 潛行冒險遊戲**，全繁體中文介面，Windows、鍵盤滑鼠操作。
所有模型、貼圖、音樂、音效都由程式產生，不使用外部素材（字型除外：霞鶩文楷 TC，OFL 授權）。

## 故事
燈主擄走了戲班子，把他們的魂火鎖進燈籠城的燈籠裡。你是從皮影戲台上掉下來的一道影子「墨影」，
要在燈光的縫隙裡潛行，一夜一夜取回魂火。

## 特色
- **光就是敵人**：站在燈光下，守衛 15 公尺外就看得見你；在黑暗裡蹲低，他得幾乎撞上你才會發現。左下角的「眼睛」即時顯示曝光程度。
- **吹熄燈籠**製造暗路，但守衛看到熄掉的燈會走過去重新點亮，正好用來調虎離山。
- **皮影紙身**：按 F 化為一張薄紙，能鑽過竹籬縫隙，守衛只能繞路。
- **影遁**衝刺、**石子**引聲、**竹簍**藏身、**木箱**掩護。
- 守衛 AI：巡邏 → 起疑「？」→ 調查 → 追捕「！」→ 搜索 → 返回，會互相呼叫、會重新點燈。
- 會旋轉的**眼燈哨塔**、終夜頭目**燈主**（多道旋轉光束，熄滅四座火盆擊敗它）。
- 標題畫面是 3D 皮影戲台，開始遊戲時鏡頭會**穿過紙幕**走進燈籠城。
- **v1.1 特效升級**：`scripts/fx/fx.gd` 一次性粒子爆發、地面衝擊波、閃光、飄字、墨跡；燈籠飄火星、熄燈冒煙；影遁殘影；被發現時打擊停頓＋鏡頭震動＋色差；魂火、火盆、頭目倒下的連環爆發；環境螢火與塵埃；月光水面波紋；水墨轉場；按鈕與面板彈跳動畫；全螢幕後製（色差、暗角、顆粒，可在設定關閉）。

## 內容
| 夜 | 名稱 | 重點 |
|---|---|---|
| 1 | 後巷 | 教學關，逐步提示所有操作 |
| 2 | 燈市 | 守衛多、攤位木箱掩護 |
| 3 | 運河 | 河水擋路不擋視線、眼燈哨塔 |
| 4 | 燈主府 | 迴廊、八名守衛、四座眼燈 |
| 5 | 燈塔（頭目） | 光束掃射、三條影命、四座火盆 |
| 隱 | 戲台之後 | 集齊 10 片皮影殘片並通關終夜後解鎖 → 真結局 |

- 評價：過關★、未被發現★、在標準時間內★（共 18 顆）。
- 成長：銅錢在「影坊」購買 5 種升級（輕足、影遁精通、石子袋、淡影、薄紙身，各 2 級）。
- 隱藏：每夜 2 片皮影殘片、1 隻黑貓「墨點」（找齊 5 隻學會「貓步」，腳步聲再降 20%）。
- 3 個存檔位置，自動存檔（每夜結算、購買升級）＋手動「儲存進度」；存檔損毀時自動改讀備份。

## 操作
| 按鍵 | 功能 |
|---|---|
| W A S D | 移動 |
| 滑鼠 | 轉動視角 |
| 按住 C／Ctrl | 蹲下（無聲、難被發現） |
| 按住 Shift | 奔跑（腳步聲大） |
| 空白鍵 | 影遁（短距離隱形衝刺） |
| F | 紙身（穿過竹籬） |
| E | 互動：吹熄燈籠、摸黑貓；頭目關按住 E 熄滅火盆 |
| 按住右鍵／左鍵 | 瞄準／丟石子 |
| V | 顯示或隱藏守衛視野 |
| Esc／P | 暫停 |

## 資料夾
```
game3/
├─ project.godot            專案設定（Compatibility 繪圖，Windows 相容性最佳）
├─ export_presets.cfg       Windows / Linux 匯出設定
├─ icon.png / icon.ico      圖示
├─ data/levels.json         六夜地圖（由 tools/levels.py 產生）
├─ assets/
│  ├─ audio/                音效與音樂（tools/gen_audio.py 產生）
│  ├─ textures/             貼圖（tools/gen_textures.py 產生）
│  ├─ fonts/                霞鶩文楷 TC 子集（tools/build_font.py 產生）
│  ├─ shaders/cutaway.gdshader  牆面透視洞
│  └─ ui_theme.tres         介面主題（tools/build_theme.gd 產生）
├─ scenes/                  title / select / level / ending 四個場景
├─ scripts/
│  ├─ autoload/             Game（存讀檔、設定、升級、場景切換）、Audio
│  ├─ actors/               玩家、皮影人偶模型、守衛 AI、眼燈、燈主
│  ├─ objects/              燈籠、拾取物、黑貓、竹簍、出口、火盆、石子
│  ├─ level/                關卡建構（文字地圖→3D）、關卡主控
│  └─ ui/                   標題、地圖與影坊、HUD、設定、說明、結局
├─ tests/                   自動測試、截圖工具
└─ tools/                   素材與資料產生腳本
```

## 開發指令
```bash
python3 tools/levels.py                     # 驗證並輸出關卡
python3 tools/gen_audio.py                  # 重新產生音訊
python3 tools/gen_textures.py               # 重新產生貼圖
python3 tools/build_font.py <LXGWWenKaiTC-Regular.ttf>   # 新增中文字後要重跑
godot --headless --path game3 -s tools/build_theme.gd   # 重建介面主題
godot --headless --path game3 res://tests/test_runner.tscn   # 自動測試（175 項）
xvfb-run godot --rendering-driver opengl3 --path game3 res://tests/screenshot.tscn -- shots=title,l1 out=/tmp/shots
godot --headless --path game3 --export-release "Windows Desktop" ../build/燈下黑.exe
```
