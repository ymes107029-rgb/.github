# 《蝕》ECLIPSE

原創動畫短片，1 分 49 秒，1920×1080、60 fps。角色、招式、劇情、配樂、音效皆為原創；畫面全部由程式繪製。

| 路徑 | 內容 |
|---|---|
| `src/scenes.js` | 分鏡、對打編排、字幕（改劇情與節奏看這裡） |
| `src/art.js` | 角色臉部、骨架、墨線與特效 |
| `src/glsl.js` | 太陽、街道、永晝、朔夜、日蝕等著色器與後製 |
| `src/timeline.js` | 每句配音的起始秒數 |
| `audio/mix.py` | 配樂與音效合成、混音 |
| `audio/vo/` | 中文配音（Kokoro v1.1-zh 語音合成，Apache-2.0） |

重建：`bash build.sh`（輸出 `out/eclipse.mp4`）

預覽單格：`node render.js still 0.5 out/s 16.9 83 105.9`
