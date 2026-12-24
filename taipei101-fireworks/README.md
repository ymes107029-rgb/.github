# 臺北 101 跨年煙火

50 秒的即時 3D 煙火秀。模型、材質、煙火、配樂全部由程式產生，沒有使用任何生成圖或外部素材。

## 執行

    npx http-server .        # 或任何靜態伺服器，開啟 index.html

操作：空白鍵播放／暫停、左右鍵跳 3 秒、M 靜音、F 全螢幕；拖曳環繞、滾輪或雙指縮放、自由視角中點擊夜空發射煙火。

## 結構

| 檔案 | 內容 |
|---|---|
| `js/tower.js` | 依真實比例建構的塔身（508 公尺、八個斗、如意、古錢幣、塔冠、LED 外牆） |
| `js/city.js` | 三萬多棟建築、地標、路燈、車流、遠山 |
| `js/nature.js` | 夜空雲層、象山樹冠 |
| `js/fireworks.js` | 煙火引擎：解析式彈道、彎曲拖尾、煙霧、光源 |
| `js/show.js` | 編排、運鏡、LED 內容 |
| `js/post.js` | HDR 泛光、曝光、色調 |
| `js/audio.js` | 配樂與爆炸聲合成 |
| `js/main.js` | 介面與互動 |

煙火位置是時間的解析函數，所以可以任意倒轉、凍結與逐格輸出。

## 工具（需 Playwright 與 ffmpeg）

    node tools/ui.mjs 截圖資料夾 [phone|desk]        # 介面測試
    node tools/audio.mjs score.wav                   # 重新合成配樂，再轉為 audio/score.mp3
    node tools/render.mjs 2560 1440 60 影格資料夾 0 3000
