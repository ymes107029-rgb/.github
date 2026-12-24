# Sakura Dream 3D

3D 植物成長網頁（櫻花、梅花、楓樹、竹子），含完整音樂與環境音效系統。手機與電腦皆可使用。

## 畫面
黑色背景中分四階段成長（約 24 秒）：發光骨架 → 樹幹 → 開花 → 花瓣飄落。
`src/scene/tree.js` 生成枝條，`materials.js` 是成長與花瓣著色器，`palette.js` 是四季配色。

可在「花園」面板切換：
- 8 種植物：櫻花、梅花、楓樹、竹子、紫藤、銀杏、松樹、柳樹（各有自己的音色）
- 6 種背景（`src/scene/backdrop.js`）：星夜、明月、富士黃昏、螢火森林、鳥居庭園、極光
- 4 種樹形（櫻、梅、楓、銀杏適用）與 7 種光色

## 執行
```bash
npm start        # 開啟 http://localhost:8080（不需安裝套件）
npm test         # 邏輯單元測試
npm run e2e      # 瀏覽器端對端測試（需要 Playwright 與 Chromium）
```
ES 模組無法直接雙擊 `index.html` 開啟，需透過上面的伺服器或任何靜態網站主機。

## 音訊
所有音樂與音效都由 Web Audio API 在瀏覽器中即時合成：沒有任何音檔，不使用任何既有作品。

| 檔案 | 內容 |
|---|---|
| `src/audio/AudioSystem.js` | 播放、淡入淡出、混音、靜音、場景同步 |
| `src/audio/compose.js` | 依固定種子生成 12 首曲目 |
| `src/audio/synth.js` | 樂器音色 |
| `src/audio/ambience.js` | 8 種環境音 |
| `src/audio/sfx.js` | 8 種植物互動音效（每種植物音色不同） |
| `src/audio/settings.js` | 音量與偏好設定保存 |

`vendor/` 是 Three.js 與其後製模組（MIT 授權，見 `vendor/THREE-LICENSE.txt`）。

## 背景風格

星夜、明月、日本和風（富士山、五重塔、鳥居、櫻花林）、中國古風、台灣風情（台北 101、天燈）、歐洲童話、熱帶海島、沙漠星夜、未來城市、螢火森林、鳥居庭園、極光。代表元素在 `src/scene/landmarks.js`。

## 特效管理中心（✨ 特效）

86 種特效、12 個分類，一鍵「極致華麗」，可任意組合；每種可調強度、速度、顏色，可單獨預覽。含五大主題、四種組合範例、自訂組合儲存、自動循環播放，以及點擊植物／花朵／地面的互動。

- `src/vfx/catalog.js`：特效資料庫
- `src/vfx/particles.js`：實例化粒子（每種有自己的形狀與運動公式）
- `src/vfx/objects.js`：幾何與著色器特效
- `src/vfx/screen.js`：全畫面後製特效
- `src/vfx/manager.js`：啟用、預覽、粒子上限、資源釋放

## 光影引擎（👑 巔峰模式）

水面倒影、體積光束、電影運鏡、音樂律動，可單獨開關，實作在 `src/scene/cinema.js`。畫面連續偏慢時會自動降低解析度。
