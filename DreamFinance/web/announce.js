// 重大訊息公告。資料由 Windows 版啟動程式下載成 announcements.js（瀏覽器無法直接向證交所讀取）。
export const MOPS = 'https://mops.twse.com.tw/mops/#/web/t05sr01_1';
export const supported = () => globalThis.location?.protocol === 'file:';

export function load() {
  if (!supported()) return Promise.resolve(null);
  return new Promise((resolve) => {
    const script = document.createElement('script');
    const done = () => { script.remove(); resolve(globalThis.DF_ANNOUNCEMENTS ?? null); };
    script.onload = script.onerror = done;
    script.src = 'announcements.js?t=' + Date.now();
    document.head.append(script);
  });
}

// codes：只看這些台股代號；keyword：代號、公司名稱或主旨
export function filter(items, { codes, keyword = '' } = {}) {
  const word = keyword.trim().toLowerCase();
  return (items ?? [])
    .filter((a) => (!codes || codes.has(a.code)) && (!word || `${a.code} ${a.name} ${a.title}`.toLowerCase().includes(word)))
    .sort((a, b) => `${b.date} ${b.time}`.localeCompare(`${a.date} ${a.time}`));
}
