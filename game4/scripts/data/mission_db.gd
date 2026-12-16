class_name MissionDB
extends RefCounted
## 任務資料。type：rings（依序穿越光環）/ deliver（把信送到所有信箱，順序自由）/ finale（光環＋追上天鯨）
## 獎牌時間由路線長度自動計算，確保一定做得到。

const CHAPTER_NAMES := ["", "第一章　晨風", "第二章　風車與麵包", "第三章　石林", "第四章　雷雲"]

# 角色：名字、代表色、頭像字
const CAST := {
	"婆婆": {"name": "鴿婆婆", "color": Color(0.55, 0.6, 0.78), "glyph": "鴿"},
	"翎": {"name": "小翎", "color": Color(0.95, 0.55, 0.3), "glyph": "翎"},
	"燕": {"name": "燕", "color": Color(0.18, 0.22, 0.38), "glyph": "燕"},
	"光": {"name": "燈塔守・阿光", "color": Color(0.95, 0.75, 0.25), "glyph": "光"},
	"麥": {"name": "麵包師・麥叔", "color": Color(0.75, 0.5, 0.28), "glyph": "麥"},
	"鈴": {"name": "風鈴匠・鈴子", "color": Color(0.45, 0.78, 0.72), "glyph": "鈴"},
	"岩": {"name": "石林村長・岩爺", "color": Color(0.5, 0.48, 0.45), "glyph": "岩"},
	"鯨": {"name": "天鯨", "color": Color(0.22, 0.36, 0.7), "glyph": "鯨"},
	"嵐": {"name": "青嵐", "color": Color(0.3, 0.62, 0.5), "glyph": "嵐"},
	"旁白": {"name": "", "color": Color(0.6, 0.65, 0.75), "glyph": "信"},
}

const INTRO_DIALOG := [
	["旁白", "在雲海之上，散落著許多浮空的島嶼。島和島之間沒有路，只有風。"],
	["旁白", "所以，這裡的信，全靠「雲海郵局」的信差們用紙鳶一封一封送出去。"],
	["婆婆", "小翎，歡迎妳！從今天起，妳就是雲海郵局的見習信差了。"],
	["翎", "鴿婆婆好！我、我會努力的！"],
	["婆婆", "這架「紙鳶號」以前是郵局最厲害的信差用的。先帶它出去飛一圈，熟悉一下風吧。"],
]

const AFTER_TUTORIAL := [
	["婆婆", "飛得真漂亮！妳天生就是吃這行飯的。"],
	["婆婆", "郵局周圍有發光的「任務光柱」，飛過去就能接下工作。完成任務會得到郵票，可以在暫停選單的「工坊」改造紙鳶號。"],
	["婆婆", "對了……每年冬天，郵局都會收到一封沒有寄件人的信，收件人寫著「給天上的鯨」。"],
	["婆婆", "等妳成為真正的信差，也許……就能把它送出去了。"],
	["旁白", "【提示】按 M 或 Tab 打開地圖。天空中還藏著風羽與失落的信，試著四處探索吧！"],
]

const WHALE_FIRST := [
	["翎", "那、那是什麼？！好大的……鯨魚？在天上游泳？！"],
	["婆婆", "（無線電）呵呵，妳看到牠了。那就是天鯨，雲海最古老的居民。"],
	["婆婆", "（無線電）牠只會出現在被風喜歡的人面前喔。"],
]

static var MISSIONS: Array = _build()

static func by_id(id: String) -> Dictionary:
	for m in MISSIONS:
		if m["id"] == id:
			return m
	return {}

static func index_of(id: String) -> int:
	for i in MISSIONS.size():
		if MISSIONS[i]["id"] == id:
			return i
	return -1

static func _spiral() -> Array:
	var out: Array = []
	for k in 8:
		var a := k * 0.9
		out.append(Vector3(-1350.0 + 160.0 * cos(a), 360.0 + 38.0 * k, 160.0 * sin(a)))
	return out

static func _build() -> Array:
	var list: Array = [
		{
			"id": "m_tutorial", "chapter": 1, "name": "初次試飛", "giver": "婆婆", "type": "rings",
			"desc": "跟著光環熟悉紙鳶號的操作：俯仰、轉彎、俯衝、上升氣流與加速。",
			"marker": Vector3(0, 165, 175), "heading": Vector3(0, 0, 1),
			"rings": [Vector3(0, 160, 300), Vector3(110, 150, 420), Vector3(260, 135, 470), Vector3(390, 100, 400),
				Vector3(430, 230, 270), Vector3(300, 200, 120), Vector3(150, 200, 40), Vector3(-60, 180, -180)],
			"hints": [
				"W / S 控制機頭上仰、下俯，A / D 轉彎。（滑鼠移動也能操控）穿過前方的光環！",
				"轉彎時紙鳶號會自動傾斜。試著向右轉，對準下一個光環。",
				"壓低機頭俯衝，可以把高度換成速度！",
				"俯衝得好！速度越快，爬升時能保留的高度就越多。",
				"看到往上飄的光點了嗎？那是上升氣流。飛進去盤旋，就能免費爬升！",
				"按住 Shift 或滑鼠左鍵使用風能加速。綠色的風能球可以立刻補充風能。",
				"Q / E 可以側滾閃避，空白鍵減速。快到了！",
				"最後一個光環！",
			],
			"par": 1.1, "reward": 40, "intro": [["婆婆", "跟著光環飛就好。慢慢來，風會幫妳的。"]],
			"outro": [],
		},
		{
			"id": "m_first_letter", "chapter": 1, "name": "第一封信", "giver": "婆婆", "type": "deliver",
			"desc": "把信送到燈塔岬的信箱。燈塔守阿光正在等。",
			"marker": Vector3(-140, 158, 115),
			"targets": [Vector3(332, 176, -192)],
			"par": 1.0, "reward": 30,
			"intro": [["婆婆", "這是妳的第一封信，寄給燈塔岬的阿光。燈塔很好找，在郵局的東北邊。"],
				["婆婆", "飛到金色的信箱光圈裡就算送達囉。"]],
			"outro": [["光", "喔！新來的信差？謝謝妳！"], ["光", "跟妳說個秘密：我晚上常常看到一條好大好大的影子，從雲上面游過去……"]],
		},
		{
			"id": "m_dawn_ring", "chapter": 1, "name": "晨風環道", "giver": "燕", "type": "rings", "rival": true,
			"desc": "和王牌信差「燕」比賽繞行晨風群島一圈。",
			"marker": Vector3(-150, 160, -70), "heading": Vector3(-0.2, 0, -1),
			"rings": [Vector3(-170, 165, -170), Vector3(-280, 180, -350), Vector3(-60, 200, -430), Vector3(200, 190, -380),
				Vector3(330, 215, -310), Vector3(470, 170, -80), Vector3(540, 150, 60), Vector3(400, 140, 330),
				Vector3(230, 150, 390), Vector3(40, 160, 330), Vector3(-150, 150, 250), Vector3(-185, 158, 85)],
			"par": 1.0, "reward": 40,
			"intro": [["燕", "妳就是新來的？哼，紙鳶號給一個新手開，真是浪費。"], ["燕", "跟我比一圈晨風環道。輸了就乖乖去送傳單吧。"]],
			"outro": [["燕", "……還算可以。下次可沒這麼簡單。"]],
		},
		{
			"id": "m_bread", "chapter": 2, "name": "熱騰騰的麵包", "giver": "麥", "type": "deliver",
			"desc": "趁麵包還熱，送到風車高原和東風台。有時間限制！",
			"marker": Vector3(1150, 215, 400),
			"targets": [Vector3(960, 240, -95), Vector3(1462, 290, -18)],
			"par": 1.0, "reward": 50, "limit_mult": 1.9,
			"intro": [["麥", "小信差！剛出爐的麵包，冷掉就不好吃了！"], ["麥", "一份給風車高原的磨坊，一份給東風台。快、快、快！"]],
			"outro": [["麥", "哈哈！還是熱的！這是給妳的，路上吃吧。"]],
		},
		{
			"id": "m_windmill_race", "chapter": 2, "name": "風車大賽", "giver": "燕", "type": "rings", "rival": true,
			"desc": "在風車之間穿梭，再次挑戰燕。",
			"marker": Vector3(840, 235, 80), "heading": Vector3(0.5, 0, -1),
			"rings": [Vector3(900, 245, 0), Vector3(990, 250, -110), Vector3(1080, 255, -220), Vector3(1190, 265, -330),
				Vector3(1310, 285, -390), Vector3(1430, 295, -220), Vector3(1500, 305, -50), Vector3(1390, 270, 120),
				Vector3(1220, 245, 150), Vector3(1020, 235, 180), Vector3(870, 230, 120)],
			"par": 1.0, "reward": 55,
			"intro": [["燕", "又是妳。這次是風車大賽，賽道上滿是旋轉的扇葉。"], ["燕", "撞上去可不只是丟臉而已喔。"]],
			"outro": [["燕", "……妳的轉彎，有點像一個人。算了，沒什麼。"]],
		},
		{
			"id": "m_fragile", "chapter": 2, "name": "易碎的風鈴", "giver": "鈴", "type": "deliver", "fragile": true,
			"desc": "把玻璃風鈴從風鈴島送到麵包鎮。任何碰撞都會讓風鈴碎掉！",
			"marker": Vector3(-200, 195, -160),
			"targets": [Vector3(1100, 215, 190)],
			"par": 0.95, "reward": 55,
			"intro": [["鈴", "這是我做過最漂亮的風鈴，要送給麵包鎮的麥叔當開店紀念。"], ["鈴", "它是玻璃做的……拜託，千萬千萬不要撞到任何東西！"]],
			"outro": [["麥", "好清脆的聲音！我要把它掛在店門口。謝啦！"]],
		},
		{
			"id": "m_canyon", "chapter": 3, "name": "石林穿梭", "giver": "燕", "type": "rings", "rival": true,
			"desc": "穿過天門，在石柱森林中與燕一決勝負。",
			"marker": Vector3(0, 200, -720), "heading": Vector3(0, 0, -1),
			"rings": WorldData.CANYON_PATH.duplicate(),
			"par": 1.0, "reward": 70,
			"intro": [["燕", "石林峽谷，是我最擅長的地方。"], ["燕", "……以前，有個人在這裡教我飛。她從天門底下穿過去，一次都沒有撞到柱子。"]],
			"outro": [["燕", "我師父叫青嵐，二十年前在暴風雨裡失蹤了。妳的飛法……跟她好像。"]],
		},
		{
			"id": "m_multi", "chapter": 3, "name": "山村三封信", "giver": "岩", "type": "deliver",
			"desc": "替岩爺送三封信：鷹巢、苔石台，還有天門的頂端。順序自己決定。",
			"marker": Vector3(0, 255, -1160),
			"targets": [Vector3(372, 348, -1505), Vector3(-372, 216, -1048), Vector3(0, 268, -900)],
			"par": 1.0, "reward": 70,
			"intro": [["岩", "年輕人，我老了，腳不方便。這三封信就拜託妳了。"], ["岩", "天門頂端住著一隻老貓頭鷹，牠也會收信喔。"]],
			"outro": [["岩", "好孩子。石林的風很亂，妳卻飛得很穩。"]],
		},
		{
			"id": "m_fog", "chapter": 3, "name": "霧中燈火", "giver": "岩", "type": "deliver", "fog": true,
			"desc": "濃霧籠罩天空。把藥草送到燈塔岬，跟著燈塔的光前進。",
			"marker": Vector3(80, 255, -1170),
			"targets": [Vector3(332, 176, -192)],
			"par": 0.95, "reward": 75,
			"intro": [["岩", "燈塔的阿光病了，我這裡有藥草。可是今天起大霧……"], ["岩", "霧裡看不到島。記住：跟著燈塔的光，還有畫面上的箭頭。"]],
			"outro": [["光", "咳咳……謝謝妳，這麼大的霧還飛過來。"], ["光", "妳知道嗎？霧散之前，我好像聽到雲下面有鯨在唱歌。"]],
		},
		{
			"id": "m_storm", "chapter": 4, "name": "雷暴信差", "giver": "婆婆", "type": "deliver", "storm": true,
			"desc": "把避雷針圖紙送到雷雲之境的三座島。小心落雷——地上出現光圈就快閃開！",
			"marker": Vector3(-700, 300, 60),
			"targets": [Vector3(-1030, 312, 110), Vector3(-1285, 372, -238), Vector3(-1460, 328, 300)],
			"par": 1.0, "reward": 90,
			"intro": [["婆婆", "雷雲之境的居民需要新的避雷針圖紙，暴風雨季要到了。"], ["婆婆", "看到黃色的警告光柱就立刻閃開，Q、E 側滾很有用。"]],
			"outro": [["婆婆", "（無線電）做得好，小翎。現在，妳已經是真正的信差了。"], ["婆婆", "（無線電）回郵局來吧。有一封信，我等了二十年才找到人送。"]],
		},
		{
			"id": "m_finale", "chapter": 4, "name": "給天上的鯨", "giver": "婆婆", "type": "finale", "storm": true,
			"desc": "沿著上升氣流盤旋進入暴風眼，把那封信交給天鯨。",
			"marker": Vector3(-800, 330, -80), "heading": Vector3(-1, 0, 0),
			"rings": _spiral(),
			"par": 1.1, "reward": 150,
			"intro": [["婆婆", "這封「給天上的鯨」的信……其實是我寫的。每年都寫。"],
				["婆婆", "二十年前，我的女兒青嵐帶著同樣的信飛進暴風眼，再也沒有回來。"],
				["婆婆", "我一直想問天鯨：她是不是在你那裡？過得好不好？"],
				["翎", "……我一定會把信送到的。"],
				["婆婆", "沿著光環在暴風中盤旋往上，天鯨就在暴風眼的中心。去吧，小翎。"]],
			"outro": [],
		},
	]
	for m in list:
		_compute_times(m)
	return list

## 依路線長度計算獎牌與限時（秒）。
static func _compute_times(m: Dictionary) -> void:
	var pts: Array = [m["marker"]]
	if m.has("rings"):
		pts.append_array(m["rings"])
	if m.has("targets"):
		var left: Array = (m["targets"] as Array).duplicate()
		var cur: Vector3 = m["marker"]
		while not left.is_empty():
			var bi := 0
			for i in left.size():
				if cur.distance_to(left[i]) < cur.distance_to(left[bi]):
					bi = i
			cur = left[bi]
			pts.append(cur)
			left.remove_at(bi)
	var length := 0.0
	var climb := 0.0
	for i in range(1, pts.size()):
		length += (pts[i] as Vector3).distance_to(pts[i - 1])
		climb += max(0.0, (pts[i] as Vector3).y - (pts[i - 1] as Vector3).y)
	if m["type"] == "finale":
		length += 300.0
	# 爬升較慢：每爬 1 公尺約多花 0.05 秒
	var base := length / 42.0 + climb * 0.05
	base *= float(m.get("par", 1.0))
	m["length"] = length
	m["gold"] = snappedf(base * 0.95, 1.0)
	m["silver"] = snappedf(base * 1.25, 1.0)
	m["bronze"] = snappedf(base * 1.6, 1.0)
	m["rival_time"] = snappedf(base * 1.12, 0.1)
	m["limit"] = snappedf(base * float(m.get("limit_mult", 2.6)), 1.0)
