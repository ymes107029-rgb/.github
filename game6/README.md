# 調律之城 City of Tunes

> 四條軌道就是四種樂器：打中音符，那個樂器就繼續演奏；漏掉音符，它就會消音、城市的燈也會暗下來。
> 你聽到的音樂，就是你演奏的結果。

Godot 4.5（GDScript）製作的 2D 節奏音樂遊戲（v1.1：加強光效、震動、轉場與動畫）。Windows 為主要平台，支援鍵盤與滑鼠，介面全繁體中文。
所有音樂、音效、角色、場景、圖示都由程式產生，沒有使用任何外部素材（字型除外：霞鶩文楷 TC，SIL OFL）。

![標題](docs/title.jpg)
![演奏](docs/play_market.jpg)
![緘默之塔](docs/play_tower.jpg)
![城市地圖](docs/map.jpg)

## 故事

一夜之間，整座城市的聲音被「緘默王」封進了沉默。你是調律學院最後一位調律師「小律」，
帶著節拍器精靈「嘀嗒」，一個街區一個街區地把鼓、低音、和聲、旋律演奏回來。

## 特色

- **分軌即樂器**：每首歌都是 4 條獨立分軌（鼓／低音／和聲／旋律）同步播放，四條軌道各控制一軌。漏掉的樂器會即時消音 1.5 拍。
- **8 首原創歌曲**，各有不同曲風：流行、Lo-fi 搖擺、合成器浪潮、搖滾、Drum & Bass、頭目戰、八音盒。
- **譜面從作曲事件自動產生**：音符落在真正的鼓點、貝斯音、和弦與旋律上，三種難度（簡單／普通／困難）。
- **特殊音符**：金色音叉音符（收集要素）、回聲音符（打中後鏡像軌道一拍後出現回聲）、聆聽段落（頭目戰中音符會隱形，要靠耳朵）。
- **城市復甦**：打得越準，背景天際線的窗戶亮得越多。
- **成長系統**：音晶、5 種能力升級、角色造型、音符造型。
- **隱藏內容**：五支失落音叉 → 隱藏歌曲「星之八音盒」→ 真結局；標題畫面的秘密角色。

## 操作

| 操作 | 按鍵 |
| --- | --- |
| 四條軌道 | D F J K（設定中可改 S D K L、方向鍵、Z X . /），或滑鼠左鍵點軌道 |
| 長押音符 | 按住到尾端通過判定線 |
| 暫停／繼續 | Esc 或 P |
| 暫停中重新開始 | R |
| 地圖切換難度 | 1 2 3 或 Tab |
| 選單 | 方向鍵＋Enter，或滑鼠 |

判定：完美 ±45 ms、很好 ±90 ms、不錯 ±135 ms。分數滿分 1,000,000；S ≥ 95 萬、A ≥ 90 萬、B ≥ 80 萬、C ≥ 70 萬。
如果覺得判定總是偏早或偏晚，到「設定 → 延遲校正」自動測量。

## 資料夾說明

```
game6/
├── project.godot            專案設定（主場景 scenes/boot.tscn，自動載入 Game、Audio）
├── export_presets.cfg       Windows 匯出設定（單一 EXE，內嵌資源）
├── icon.png / icon.ico      遊戲圖示（tools/gen_icon.py 產生）
├── assets/
│   ├── audio/music/         每首歌 4 個分軌 *_drums/bass/harm/lead.ogg，另有 title/workshop/ending 背景音樂
│   ├── audio/sfx/           介面與遊戲音效 .wav
│   └── fonts/               霞鶩文楷 TC 子集字型與授權
├── data/charts/             8 首歌的譜面 JSON（三種難度、段落資訊）
├── scenes/                  場景：boot、title、map、play、result、workshop、ending
├── scripts/
│   ├── autoload/game.gd     歌曲資料、設定、3 個存檔欄位、進度、升級、場景切換
│   ├── autoload/audio.gd    音訊匯流排、音效池、背景音樂、試聽
│   ├── play/play.gd         演奏核心：同步、判定、長押、回聲、隱形音符、生命、分數、特效、頭目
│   ├── ui/                  標題、地圖、結算、工坊、結局、設定、說明、延遲校正、對話框、背景、角色繪製
│   └── story.gd             劇情台詞與教學提示
├── tools/
│   ├── gen_audio.py         作曲＋合成所有音樂、音效，並自動產生譜面（numpy + ffmpeg）
│   ├── gen_icon.py          產生圖示
│   └── build_font.py        依程式中用到的字縮減字型
├── tests/
│   ├── test_runner.tscn     自動測試（譜面、存檔、成長、場景、全部歌曲自動演奏、失敗流程…）
│   ├── check.tscn           檢查所有腳本能否編譯
│   └── screenshot.tscn      產生截圖
└── docs/                    截圖
```

## 開發指令

```bash
# 重新產生音樂、音效與譜面（需要 python3、numpy、ffmpeg）
python3 tools/gen_audio.py
python3 tools/gen_audio.py charts      # 只重產譜面
# 新增中文字後重建字型子集
python3 tools/build_font.py LXGWWenKaiTC-Regular.ttf
# 自動測試
godot --headless --path . res://tests/test_runner.tscn
# 匯出 Windows EXE（需安裝 4.5.1 匯出範本）
godot --headless --path . --export-release "Windows Desktop" build/windows/CityOfTunes.exe
```

存檔位置（Windows）：`%APPDATA%\Godot\app_userdata\調律之城\`（slot_0~2.json、settings.json；每次寫入都保留 .bak 備份）。
