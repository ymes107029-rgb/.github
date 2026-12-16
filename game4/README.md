# 雲海郵差 Cloudsea Courier

駕駛紙鳶號穿越浮空群島的 **3D 滑翔送信冒險**（Godot 4.5、GDScript、Windows、鍵盤＋滑鼠、全繁體中文）。

![主選單](docs/menu.jpg)

## 遊戲特色
- **能量式滑翔飛行**：紙鳶號沒有引擎，俯衝把高度換成速度、爬升會減速、太慢會失速；乘著上升氣流盤旋爬升，用風能加速與側滾閃避。
- **四個區域**：晨風群島、風車高原（旋轉的風車扇葉）、石林峽谷（上百公尺的石柱森林與天門）、雷雲之境（落雷警告與暴風）。
- **11 個任務、4 個章節**：送信（自由順序、時間限制、易碎品、濃霧）、光環競速（與對手「燕」的即時對戰），以及最終任務「給天上的鯨」。
- **成長**：任務依時間給金銀銅牌與郵票，在工坊升級寬展翼、尾翼、風能槽、機身；7 種塗裝。
- **探索與秘密**：30 根風羽、12 封失落的信（串起整個故事的另一半）、天鯨初遇、從天門底下穿過、雲海裡的巨大訪客……收集齊全後會開啟真結局。
- 所有 3D 模型、動畫、音樂與音效都由程式產生，沒有外部素材。

| | |
|---|---|
| ![](docs/flight_hub.jpg) | ![](docs/flight_canyon.jpg) |
| ![](docs/flight_whale.jpg) | ![](docs/flight_storm.jpg) |
| ![](docs/mission_race.jpg) | ![](docs/map.jpg) |

## 操作
| 按鍵 | 功能 |
|---|---|
| W / ↑、S / ↓ | 機頭上仰／下俯（設定可反轉） |
| A / ←、D / → | 左轉／右轉 |
| 滑鼠移動 | 直接操控（設定可關閉） |
| Shift／滑鼠左鍵 | 風能加速 |
| Q / E | 側滾閃避 |
| 空白鍵／Ctrl | 減速 |
| 按住滑鼠右鍵 | 自由環視 |
| V | 切換鏡頭距離 |
| M / Tab | 大地圖 |
| Esc / P | 暫停選單（工坊、日誌、設定、存檔） |

## 資料夾結構
```
game4/
├─ project.godot          專案設定（主場景 scenes/menu.tscn）
├─ export_presets.cfg     Windows 匯出設定（另有 Linux 測試用）
├─ icon.png / icon.ico    圖示（tools/gen_icon.py 產生）
├─ scenes/                menu、flight（遊戲主場景）、ending
├─ scripts/
│  ├─ autoload/           game.gd（存檔、設定、升級、介面主題）、audio.gd（音樂與音效）
│  ├─ data/               world_data.gd（島嶼、石柱、氣流、收集品）、mission_db.gd（任務、對話、角色）
│  ├─ world/              world.gd（建立整個世界）、meshkit.gd（低多邊形網格工具）、whale.gd、著色器
│  ├─ flight/             glider.gd（飛行物理）、glider_model.gd（紙鳶外觀）、camera_rig.gd
│  ├─ game/               flight.gd（任務流程、收集、天氣、秘密）、props.gd（光環、信箱等道具）
│  └─ ui/                 hud、dialog、panels（設定／說明／工坊／日誌）、map_view、menu、ending
├─ assets/                字型子集（霞鶩文楷 TC，OFL）、程式合成的音樂與音效
├─ tools/                 gen_audio.py、gen_icon.py、build_font.py
├─ tests/                 test_runner（558 項自動測試＋自動駕駛實飛）、screenshot
└─ docs/                  截圖
```

## 開發
```bash
# 自動測試（加上 -- --ai 會讓自動駕駛實際飛完 10 個任務）
godot --headless --path game4 --fixed-fps 60 res://tests/test_runner.tscn
# 截圖
xvfb-run -a godot --path game4 --rendering-driver opengl3 res://tests/screenshot.tscn
# 匯出 Windows 版
godot --headless --path game4 --export-release "Windows Desktop" build/windows/CloudseaCourier.exe
# 重新產生素材
python3 tools/gen_audio.py && python3 tools/gen_icon.py
python3 tools/build_font.py <完整的 LXGWWenKaiTC-Regular.ttf>   # 新增中文字後要重跑
```
