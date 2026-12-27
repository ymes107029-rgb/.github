const FULL = { maxWidth: "infinity", maxHeight: "infinity" };
const draw = (d, w, h, paint) => Path({ d, width: w, height: h, ...paint });
const system = ({ ground = { light: "#FFFFFF", dark: "#1F1F1F" }, well = { light: "#F4F4F4", dark: "#2C2C2C" }, ink = { light: "#1A1A1A", dark: "#EFEFEF" }, gray = { light: "#1A1A1AB3", dark: "#EFEFEFB3" }, accent = ink, muted = { light: "#1A1A1A9E", dark: "#EFEFEF8C" } } = {}) => {
  const t = (s, font, weight, o = {}) => Text(String(s), { font, weight, color: ink, lineLimit: 1, ...o }), pill = (label, color, { icon, font = 15, ...o }) => HStack({ spacing: 6, clip: "capsule", ...o }, icon ? Icon(icon, { font: 17, weight: "semibold", color }) : null, t(label, font, "semibold", { color, padding: { trailing: icon ? 4 : 0 } }));
  return { ground, well, ink, gray, accent, muted, t, second: (s, font = 15, o = {}) => t(s, font, "regular", { color: gray, ...o }),
    main: (label, action, args, o) => Button({ action, args, hidden: o?.hidden }, pill(label, ground, { height: 40, padding: { horizontal: 16 }, background: ink, ...o, hidden: undefined })),
    quiet: (label, action, args, o) => Button({ action, args, hidden: o?.hidden }, pill(label, ink, { height: 32, padding: { horizontal: 12 }, border: { color: { color: ink, opacity: 0.2 }, width: 1 }, ...o, hidden: undefined })),
    round: (icon, label, action, args, o) => Button({ action, args, hidden: o?.hidden }, Icon(icon, { label, font: 17, color: gray, width: 32, height: 32, ...o, hidden: undefined })),
    tile: (name, o = {}) => Icon(name, { font: 20, color: accent, width: 36, height: 36, background: well, cornerRadius: 12, ...o }),
    hero: (label, value, font = 34, o = {}) => VStack({ align: "leading", spacing: 2 }, t(label, 15, "regular", { color: gray }), t(value, font, "bold", { contentTransition: "numericText", accentable: true, ...o })),
    pair: (title, line, font = 15, o = {}) => VStack({ align: "leading", spacing: font > 13 ? 6 : 4, maxWidth: "infinity", frameAlign: "leading" }, t(title, font, "semibold", o), line ? t(line, font, "regular", { color: gray, ...o }) : null),
    chip: (value, font = 15, o = {}) => t(value, font, "bold", { color: ground, background: accent, cornerRadius: 10, height: 36, padding: { horizontal: 8 }, ...o }),
    box: (o, ...kids) => VStack({ align: "leading", spacing: 6, padding: 12, background: well, cornerRadius: 16, ...o }, kids),
    root: { containerBackground: { linear: [ground, ground] }, tint: accent, color: ink, lineGap: 3, padding: 4, ...FULL } }; };

const DAY = 86400000;
const dayAt = (year, month, day) => Date.UTC(year, month - 1, day) / DAY;                                           // month: 1 to 12. dayAt(2026, 11, 31) is Dec 1
const FORMATS = new Map(), formatOf = (locale, options) => { const key = locale + JSON.stringify(options); if (!FORMATS.has(key)) FORMATS.set(key, new Intl.DateTimeFormat(locale, options)); return FORMATS.get(key); };   // each format is made 1 time: to make one is slow
const dayOf = (when, zone) => {   // NaN when there is no date: null, "", a text that is no date. Guard it, and show a dash
  if (typeof when === "string" && /^\d{4}-\d{2}-\d{2}([T ][\d:.]+)?$/.test(when)) return dayAt(+when.slice(0, 4), +when.slice(5, 7), +when.slice(8, 10));
  if (typeof when === "number" && Math.abs(when) < 1e7) return when;   // a day already
  const date = new Date(typeof when === "number" && when >= 1e9 && when < 4e9 ? when * 1000 : when ?? NaN), p = {};   // 1e9 to 4e9 are the seconds of 2001 to 2096. As ms they would be 5 weeks of 1970
  if (isNaN(date)) return NaN;
  for (const { type, value } of formatOf("en-US", { timeZone: zone, year: "numeric", month: "numeric", day: "numeric" }).formatToParts(date)) p[type] = +value;
  return dayAt(p.year, p.month, p.day);
};
const partsOf = day => { const d = new Date(day * DAY); return { year: d.getUTCFullYear(), month: d.getUTCMonth() + 1, n: d.getUTCDate(), weekday: d.getUTCDay() }; };   // weekday: 0 is Sunday
const line = (color, lineWidth = 2) => ({ stroke: color, lineWidth, lineCap: "round" });
const onGrid = s => s.match(/[A-Z][^A-Z]*/g).map(c => [c[0], ...(c.slice(1).match(/[\d.]+/g) || []).map((v, i) => (c[0] === "A" && i > 2 ? +v : v / 20))]);   // a line on a grid of 20 x 20
const SKY_GLYPHS = { low: "M5 17.4C3.3 17.4 2 16.1 2 14.4C2 12.9 3.1 11.6 4.6 11.4C5.3 9.6 7 8.4 9 8.4C11.4 8.4 13.3 10.1 13.7 12.4C14.9 12.7 15.8 13.7 15.8 14.9C15.8 16.3 14.7 17.4 13.3 17.4Z", mid: "M5.6 15.6C3.7 15.6 2.2 14.1 2.2 12.2C2.2 10.5 3.5 9 5.2 8.8C6 6.4 7.9 4.6 10.2 4.6C12.9 4.6 15.1 6.8 15.5 9.6C16.9 9.9 17.8 11.2 17.8 12.6C17.8 14.3 16.6 15.6 15 15.6Z", high: "M5.6 12.4C3.7 12.4 2.2 10.9 2.2 9C2.2 7.3 3.5 5.8 5.2 5.6C6 3.6 7.9 2.2 10.2 2.2C12.9 2.2 15.1 4.2 15.5 6.8C16.9 7.1 17.8 8.2 17.8 9.6C17.8 11.2 16.6 12.4 15 12.4Z",
  sun: "M9.4 6.8C9.9 5.2 11.4 4.2 13 4.2C15.1 4.2 16.8 5.9 16.8 8C16.8 9.1 16.3 10.1 15.6 10.8C15.3 10.7 15.1 10.6 14.9 10.6C14 8.4 11.9 6.9 9.4 6.8Z", rays: "M13 1L13 2.2M17.9 3.1L17.1 3.9M20 8L18.8 8M8.1 3.1L8.9 3.9", moon: "M10.4 6.9C10.5 4.6 11.9 2.7 13.9 2C13.5 4.9 15.6 7.6 18.6 7.7C18.1 9.3 16.9 10.5 15.4 11C15.2 10.9 15.1 10.8 14.9 10.7C14.1 8.7 12.4 7.3 10.4 6.9Z",
  rain: "M6.4 14.6L5.4 17.8M10.4 14.6L9.4 17.8M14.4 14.6L13.4 17.8", drizzle: "M6 14.8L5.7 15.8M10 16.6L9.7 17.6M14 14.8L13.7 15.8", snow: "M6 15.2L6 15.3M10 15.2L10 15.3M14 15.2L14 15.3M8 17.8L8 17.9M12 17.8L12 17.9", fog: "M4 14.9L14 14.9M6 17.6L16 17.6", storm: "M10.8 13.2L7.6 16.6L9.8 16.6L9 19.4L12.6 15.6L10.2 15.6Z" };
const skyGlyph = (kind, font, cloud, sun, wet = cloud, night = false) => { const s = font * 1.2, fill = (k, c) => draw(onGrid(SKY_GLYPHS[k]), s, s, { fill: c }), rule = (k, c, w = 13) => draw(onGrid(SKY_GLYPHS[k]), s, s, line(c, s / w));   // the weather. kind: clear, partly, cloud, fog, drizzle, rain, snow, storm. cloud, sun, wet: colors
  return kind === "clear" ? Icon(night ? "moon" : "sun", { style: "fill", font, color: sun, label: kind }) : ZStack({ width: s, height: s, label: kind }, kind === "partly" ? [fill("low", cloud), fill(night ? "moon" : "sun", sun), night ? null : rule("rays", sun, 16)] : kind === "cloud" ? fill("mid", cloud) : [fill("high", cloud), kind === "storm" ? fill(kind, sun) : rule(kind, kind === "rain" || kind === "drizzle" ? wet : cloud, kind === "snow" ? 11 : 13)]); };

const partsHour = (ms, zone) => +formatOf("en-GB", { hour: "2-digit", hourCycle: "h23", timeZone: zone }).format(new Date(ms));
const P = (light, dark) => ({ light, dark });
// The ground follows the weather. White ink passes on each.
const LOOKS = { clearDay: P("#1769D2", "#0E3566"), cloudyDay: P("#376CB4", "#1C3760"), rain: P("#2C4A8C", "#18284F"), snow: P("#4A6FB0", "#273C63"), clearNight: "#1D2870", cloudyNight: "#2B3554" };
const INK = "#FFFFFF", SOFT = "#FFFFFFD0", TRACK = "#FFFFFF2E", SUN = "#FFD15C", LEFT = { maxWidth: "infinity", frameAlign: "leading" };
const wet = c => (c >= 51 && c <= 67) || (c >= 80 && c <= 82) || c >= 95, white = c => (c >= 71 && c <= 77) || c === 85 || c === 86;
const kind = (c, day) => (white(c) ? "snow" : wet(c) ? "rain" : c >= 3 ? (day ? "cloudyDay" : "cloudyNight") : day ? "clearDay" : "clearNight");
const word = c => (c === 0 ? "晴朗" : c === 1 ? "大致晴朗" : c === 2 ? "局部多雲" : c === 3 ? "陰天" : c <= 48 ? "有霧" : c <= 57 ? "毛毛雨" : c <= 67 ? "下雨" : c <= 77 ? "下雪" : c <= 82 ? "陣雨" : c <= 86 ? "陣雪" : "雷雨");
const skyOf = (c, day, size = 17) => skyGlyph(c === 0 ? "clear" : c <= 2 ? "partly" : c === 3 ? "cloud" : c <= 48 ? "fog" : c <= 57 ? "drizzle" : white(c) ? "snow" : c >= 95 ? "storm" : "rain", size, INK, SUN, "#9AD8FF", !day);
const deg = v => (typeof v === "number" ? Math.round(v) + "°" : "–");
const WEEK = "日一二三四五六";
const md = day => { const p = partsOf(day); return p.month + "/" + p.n; }, week = day => "週" + WEEK[partsOf(day).weekday];
const fullDate = day => { const p = partsOf(day); return p.month + "月" + p.n + "日 " + week(day); };
const settingsOf = ctx => ctx.settings ?? Object.fromEntries(Object.entries(widget.settings).map(([key, s]) => [key, s.default]));

const get = async (url, name) => { const r = await fetch(url); if (!r.ok) throw new Error("HTTP " + r.status + " for " + name + ": " + (await r.text()).slice(0, 200)); return r.json(); };
const country = code => { try { return new Intl.DisplayNames(["zh-Hant-TW"], { type: "region" }).of(code) ?? ""; } catch { return ""; } };
// A typed city. The name stays as typed: the service's Chinese names can be simplified ones.
const find = async text => {
  const latin = /^[\x00-\u024F]+$/.test(text), ask = async name => (await get("https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(name) + "&count=1&language=" + (latin ? "en" : "zh") + "&format=json", "city")).results?.[0];
  let hit = await ask(text);
  if (!hit) { const parts = text.split(/\s+/), n = parts.length;
    const more = latin ? (text.includes(",") ? [] : [1, 2].filter(k => n > k).map(k => parts.slice(0, n - k).join(" ") + ", " + parts.slice(n - k).join(" "))) : text.length > 2 ? [text.replace(/[市縣區鄉鎮]$/, "")].filter(x => x !== text) : [];
    hit = (await Promise.all(more.map(ask))).find(Boolean); }
  if (!hit) return null;
  return { latitude: hit.latitude, longitude: hit.longitude, name: latin ? hit.name + ", " + (/^(US|CA|AU)$/.test(hit.country_code) && hit.admin1 ? hit.admin1 : country(hit.country_code) || hit.country) : text + " · " + country(hit.country_code) };
};
// What holds at ctx.now: the hour that has begun, today, the days from today on. null with no data for now.
const view = ctx => { const w = ctx.state.w; if (!w) return null;
  const today = dayOf(ctx.now, w.zone), days = w.days.filter(d => d.day >= today), i = w.hours.findIndex(h => h.at <= ctx.now && ctx.now < h.at + 3600000);
  if (i < 0 || !days.length || days[0].day !== today) return null;
  const fresh = ctx.now - w.at < 1800000, h = w.hours[i];
  return { w, today, days, d: days[0], temp: fresh ? w.temp : h.temp, code: fresh ? w.code : h.code, day: h.day, next: w.hours.slice(i + 1, i + 7) }; };
const span = d => Math.round(d.lo) + "~" + deg(d.hi);
const rain = d => (typeof d.rain === "number" ? "降雨 " + d.rain + "%" : "");

widget = {
  layout: 2,
  settings: { location: { title: "城市", type: "text", default: "", reload: true } },
  perSettings: ["w", "place", "err"],
  initialState: { w: null, place: "", err: "" },
  refreshMinutes: 30,
  leftOut: { small: ["refresh"] },
  async load(ctx) {
    const s = ctx.state, typed = settingsOf(ctx).location.trim();
    const fail = err => { s.w = null; s.place = ""; s.err = err; };
    let here;
    if (typed) { here = await find(typed); if (!here) return fail("找不到城市"); }
    else try { const l = await location.current({ maxAge: 600, place: true }); here = { latitude: l.latitude, longitude: l.longitude, name: l.place?.city ?? l.place?.name ?? "" }; }
    catch (e) { if (!s.w) throw e; return fail("沒有位置"); }
    const r = await get("https://api.open-meteo.com/v1/forecast?latitude=" + here.latitude.toFixed(2) + "&longitude=" + here.longitude.toFixed(2)
      + "&current=temperature_2m,weather_code&hourly=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_probability_max&forecast_days=9&timezone=auto&temperature_unit=" + ctx.units.temperature, "forecast");
    const ms = t => Date.parse(t + ":00Z") - r.utc_offset_seconds * 1000, H = r.hourly, D = r.daily;
    s.w = { zone: r.timezone, at: ctx.now, temp: r.current.temperature_2m, code: r.current.weather_code,
      hours: H.time.slice(0, 72).map((t, i) => ({ at: ms(t), temp: H.temperature_2m[i], code: H.weather_code[i] ?? 3, day: H.is_day[i] === 1 })),
      days: D.time.map((t, i) => ({ day: dayOf(t, r.timezone), hi: D.temperature_2m_max[i], lo: D.temperature_2m_min[i], code: D.weather_code[i] ?? 3, rain: D.precipitation_probability_max?.[i] ?? null })).filter(d => typeof d.hi === "number" && typeof d.lo === "number") };
    s.place = here.name; s.err = "";
  },
  actions: { async refresh(ctx) { await widget.load(ctx); } },
  timeline(ctx) { const next = Math.ceil((ctx.now + 1000) / 3600000) * 3600000; return Array.from({ length: 12 }, (_, i) => ({ at: next + i * 3600000, state: {} })); },
  render(ctx) {
    const f = ctx.family, v = view(ctx), small = f === "small", look = LOOKS[v ? kind(v.code, v.day) : "cloudyDay"];
    const { t, second, round, root } = system({ ground: look, well: TRACK, ink: INK, gray: SOFT, accent: SUN }), digits = { monospacedDigit: true };
    const again = o => round("arrow-clockwise", "重新整理", "refresh", {}, { frameAlign: "topTrailing", ...o });
    if (!v) return VStack({ ...root, align: "leading", spacing: 4 }, HStack({ align: "top", maxWidth: "infinity" }, skyOf(2, true, small ? 34 : 56), Spacer(), small ? null : again()), Spacer({ minLength: 0 }),
      t(fullDate(dayOf(ctx.now, ctx.timeZone)), 15, "semibold", LEFT), t(ctx.state.err || (ctx.loadError ? "暫時沒有天氣" : "正在取得天氣"), 15, "regular", { ...LEFT, color: SOFT }));
    const temp = (font, o) => t(deg(v.temp), font, "bold", { contentTransition: "numericText", accentable: true, fixedSize: true, ...o });
    const place = o => second(ctx.state.place || "目前位置", 13, { ...LEFT, lineLimit: 1, minScale: 0.7, ...o });
    if (small) return VStack({ ...root, align: "leading", spacing: 4 }, t(fullDate(v.today), 15, "semibold", LEFT), HStack({ maxWidth: "infinity" }, temp(34), Spacer(), skyOf(v.code, v.day, 34)), Spacer({ minLength: 0 }),
      HStack({ spacing: 6, ...LEFT }, t(word(v.code), 13, "semibold", { fixedSize: true }), second(span(v.d), 13, digits)), place());
    if (f === "medium") return HStack({ ...root, spacing: 16 },
      VStack({ align: "leading", spacing: 4, width: 114, maxHeight: "infinity" }, t(fullDate(v.today), 15, "semibold", LEFT), HStack({ spacing: 12, ...LEFT }, temp(34), skyOf(v.code, v.day, 34)), Spacer({ minLength: 0 }),
        HStack({ spacing: 6, ...LEFT }, t(word(v.code), 13, "semibold", { fixedSize: true }), second(span(v.d), 13, digits)), place()),
      HStack({ spacing: 0, ...FULL }, v.days.slice(1, 5).map((d, i) => [i ? Spacer({ minLength: 0 }) : null, VStack({ spacing: 4, width: 40 }, t(week(d.day), 13, "semibold"), second(md(d.day), 13, digits), ZStack({ height: 26 }, skyOf(d.code, true)), t(deg(d.hi), 13, "semibold", digits), second(deg(d.lo), 13, digits))])));
    const top = VStack({ align: "leading", spacing: 4, ...LEFT }, HStack({ align: "top", maxWidth: "infinity", height: 32 }, t(fullDate(v.today), 20, "semibold", LEFT), f === "extraWide" ? null : again()),
      HStack({ spacing: 16, ...LEFT }, skyOf(v.code, v.day, 56), temp(48), VStack({ align: "leading", spacing: 6, ...LEFT }, t(word(v.code), 15, "semibold", LEFT), second(span(v.d), 15, { ...digits, ...LEFT }), rain(v.d) ? second(rain(v.d), 15, LEFT) : null)), place({ font: 15 }));
    // The thermometer of each day, all on the scale of the days that show.
    const rows = (n, height, W) => { const days = v.days.slice(0, n), low = Math.min(...days.map(d => d.lo)), high = Math.max(...days.map(d => d.hi)), bar = W - 218, x = q => bar * (q - low) / Math.max(1, high - low), right = { ...digits, width: 34, frameAlign: "trailing" };
      return VStack({ spacing: 0, maxWidth: "infinity" }, days.map((d, i) => HStack({ spacing: 8, height, maxWidth: "infinity" }, t(i ? week(d.day) : "今天", 15, "semibold", { width: 38, frameAlign: "leading" }), second(md(d.day), 15, { ...digits, width: 46, frameAlign: "leading" }), ZStack({ width: 26 }, skyOf(d.code, true)),
        second(deg(d.lo), 15, right), ZStack({ align: "leading", width: bar, height: 8 }, Capsule({ fill: TRACK, width: bar, height: 8 }), Capsule({ fill: SUN, width: Math.max(8, x(d.hi) - x(d.lo)), height: 8, offset: { x: Math.min(x(d.lo), bar - 8) } })), t(deg(d.hi), 15, "semibold", right)))); };
    const hours = HStack({ spacing: 0, maxWidth: "infinity" }, v.next.map((h, i) => [i ? Spacer({ minLength: 0 }) : null, VStack({ spacing: 6, width: 42 }, second(partsHour(h.at, v.w.zone) + "時", 15, { ...digits, fixedSize: true }), ZStack({ height: 26 }, skyOf(h.code, h.day, 20)), t(deg(h.temp), 15, "semibold", digits))]));
    if (f === "large") return VStack({ ...root, spacing: 0 }, top, Spacer({ minLength: 0 }), rows(5, 35, 302));
    if (f === "extraWide") return HStack({ ...root, spacing: 32 }, VStack({ spacing: 0, ...FULL }, top, Spacer(), hours), VStack({ spacing: 0, ...FULL }, HStack({ height: 32, maxWidth: "infinity" }, t("七天預報", 17, "semibold", LEFT), again({ frameAlign: "trailing" })), Spacer({ minLength: 0 }), rows(7, 40, 335)));
    return VStack({ ...root, spacing: 0 }, top, Spacer({ minLength: 0 }), hours, Spacer({ minLength: 0 }), rows(7, 38, 302));
  },
  extraWide: ctx => widget.render(ctx),
  lockScreen: {
    circular: ctx => { const v = view(ctx); return v ? Gauge({ value: Math.min(Math.max(v.temp, v.d.lo), v.d.hi), min: v.d.lo, max: Math.max(v.d.hi, v.d.lo + 1), valueLabel: deg(v.temp), label: "氣溫", style: "circular" }) : Icon("cloud-sun", { font: 28, label: "天氣" }); },
    rectangular: ctx => { const v = view(ctx), T = (s, o) => Text(s, { font: 15, lineLimit: 1, ...o }); return VStack({ align: "leading", spacing: 0, maxWidth: "infinity", frameAlign: "leading" },
      T(fullDate(v ? v.today : dayOf(ctx.now, ctx.timeZone)), { weight: "semibold" }), T(v ? deg(v.temp) + " " + word(v.code) : "還沒有天氣"), v ? T(span(v.d)) : null); },
    inline: ctx => { const v = view(ctx); return Text(v ? deg(v.temp) + " " + word(v.code) + "，" + span(v.d) : "還沒有天氣"); },
  },
};
