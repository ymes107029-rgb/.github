// 固定內容：選項、檢查表、內建程式片段。個人資料不放在這裡，存在 db 的 app/state。
const TYPES=['新功能','修錯誤','調手感','改畫面','改音效','變順暢','調難度','寫程式'];
const STAT=['待辦','進行中','待試玩','完成'];
const KEEP=['目前的手感','難度','畫面風格','操作按鍵','存檔資料','音效'];
const ACCEPT=['手機觸控也能操作','電腦鍵盤滑鼠也能操作','不能比現在卡','舊存檔要讀得到','畫面文字全用繁體中文','做完先自己測試再交給我','告訴我改了哪些數值'];
const CHECKS=[['手機直向和橫向都能玩','按鈕沒有被瀏海或底部橫條擋住'],['連續玩 10 分鐘不變卡','注意手機發燙和掉幀'],['第一次玩的人看得懂','不解釋，請別人試玩一次'],['暫停、切到別的 App 再回來正常','聲音和時間要停住'],['輸了可以馬上重來','不用重新整理頁面'],['關掉再開，存檔還在','等級、金幣、設定都要保留'],['音效和音樂可以分開關','音量不會突然變大'],['沒有簡體字和錯字','每個選單都點開看'],['沒有使用別人的角色、圖片或音樂','聲音素材要確認授權'],['分享連結用別人的手機打得開','用沒登入你帳號的手機測']];
const SNIPS=[
['固定步長遊戲迴圈','不同手機的更新率不同，用它讓速度一致',`const STEP = 1 / 60;
let last = performance.now(), acc = 0;
function loop(now) {
  // 上限 0.1 秒：切回 App 時不會一次跑太多步
  acc += Math.min((now - last) / 1000, 0.1);
  last = now;
  while (acc >= STEP) { update(STEP); acc -= STEP; }
  draw();
  requestAnimationFrame(loop);
}
requestAnimationFrame(loop);`],
['跳躍手感：土狼時間與預先輸入','離開平台後短時間仍可跳，落地前先按也算',`const COYOTE = 0.1, BUFFER = 0.12;
let coyote = 0, buffer = 0;
function updateJump(p, dt, pressed) {
  coyote = p.onGround ? COYOTE : coyote - dt;
  buffer = pressed ? BUFFER : buffer - dt;
  if (coyote > 0 && buffer > 0) {
    p.vy = -p.jumpSpeed;
    coyote = buffer = 0;
  }
}`],
['安全存檔','存檔壞掉或被瀏覽器封鎖時不會當機',`const KEY = 'mygame-save-v1';
const DEFAULT = { level: 1, coins: 0 };
function load() {
  try { return { ...DEFAULT, ...JSON.parse(localStorage.getItem(KEY)) }; }
  catch { return { ...DEFAULT }; }
}
function save(data) {
  try { localStorage.setItem(KEY, JSON.stringify(data)); return true; }
  catch { return false; }
}`],
['畫面震動','擊中或爆炸時使用，會自己平滑停下',`let shake = 0;
const hit = power => { shake = Math.max(shake, power); };
function applyShake(ctx, dt) {
  shake *= Math.exp(-8 * dt);
  const a = Math.random() * Math.PI * 2;
  ctx.translate(Math.cos(a) * shake, Math.sin(a) * shake);
}`],
['物件池','子彈和粒子重複使用，減少卡頓',`class Pool {
  constructor(make) { this.make = make; this.free = []; this.live = []; }
  spawn(init) {
    const o = this.free.pop() || this.make();
    init(o); o.dead = false; this.live.push(o);
    return o;
  }
  update(dt) {
    for (let i = this.live.length - 1; i >= 0; i--) {
      const o = this.live[i];
      o.update(dt);
      if (o.dead) {
        this.live[i] = this.live[this.live.length - 1];
        this.live.pop(); this.free.push(o);
      }
    }
  }
}`]];
