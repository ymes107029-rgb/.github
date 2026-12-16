extends Control
## 結局畫面：一般結局與真結局，含捲動字幕與遊玩統計。

const NORMAL := [
	"燈主墜落的那一刻，滿城的燈籠同時熄了。",
	"被鎖在燈裡的魂火一盞一盞飄了出來，回到戲班子的身上。",
	"鑼鼓響起，戲台重新亮燈——這一次，是他們自己點的燈。",
	"沒有人注意到台下那道影子。",
	"影子本來就不需要被注意。",
	"它只是安靜地，回到了幕後。",
]
const NORMAL_HINT := "……城裡還散落著皮影殘片。也許，故事還沒有說完。"
const NORMAL_UNLOCK := "十片殘片在你手中微微發燙。戲台之後，有一扇從未打開的門。（地圖上出現了「隱夜」）"
const TRUE := [
	"幕後的最深處，坐著一個老人。",
	"他是戲班的班主，也是你的主人——在燈主出現之前。",
	"「燈主想要一座永遠不會暗下來的城，」老人說，",
	"「可是沒有影子的戲，誰也看不懂。」",
	"他把十片殘片拼回你的身上。你第一次感覺到了自己的形狀。",
	"「去吧，」他說，「這回你不必再躲。」",
	"那天晚上，燈籠城的戲台上多了一個角色。",
	"台下的孩子們指著它大笑：那是一道會自己走路的影子。",
	"",
	"—— 真結局：燈下之影 ——",
]
const CREDITS := [
	"《燈下黑 UNDER THE LAMP》",
	"",
	"企劃・程式・美術・音樂・音效",
	"全部以程式即時生成",
	"",
	"引擎：Godot 4（GDScript）",
	"字型：霞鶩文楷 TC（SIL Open Font License）",
	"",
	"感謝遊玩",
]

var scroll: VBoxContainer
var _t := 0.0
var _speed := 38.0
var _bg: ColorRect

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.play_music("mus_ending", 2.0)
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float t = 0.0;
uniform float truth = 0.0;
void fragment() {
	vec3 night = vec3(0.02, 0.03, 0.08);
	vec3 dawn = mix(vec3(0.9, 0.45, 0.25), vec3(0.6, 0.45, 0.85), truth);
	float k = clamp(t / 40.0, 0.0, 1.0);
	float h = 1.0 - UV.y;
	vec3 c = mix(night, mix(night, dawn, 1.0 - h), k * 0.85);
	float glow = exp(-pow((UV.x - 0.5) * 3.0, 2.0) - pow((UV.y - 1.0) * 4.0, 2.0)) * k;
	COLOR = vec4(c + vec3(1.0, 0.7, 0.4) * glow * 0.6, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("truth", 1.0 if Game.ending_kind == "true" else 0.0)
	_bg.material = m
	add_child(_bg)
	var clip := Control.new()
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.clip_contents = true
	add_child(clip)
	scroll = UIKit.vbox(26)
	scroll.size = Vector2(1200, 10)
	clip.add_child(scroll)
	var lines: Array = TRUE if Game.ending_kind == "true" else NORMAL
	scroll.add_child(UIKit.title("真結局" if Game.ending_kind == "true" else "結局", 72))
	for l in lines:
		var lab := UIKit.label(l, 32, Color(0.95, 0.92, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
		lab.custom_minimum_size = Vector2(1200, 0)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		scroll.add_child(lab)
	if Game.ending_kind == "normal":
		var hint := NORMAL_UNLOCK if Game.all_fragments() else NORMAL_HINT
		var hl := UIKit.label(hint, 28, Color(0.8, 0.65, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
		hl.custom_minimum_size = Vector2(1200, 0)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		scroll.add_child(hl)
	scroll.add_child(Control.new())
	var d := Game.data
	var stars := 0
	for k in d["stars"]:
		stars += int(d["stars"][k])
	var stats := [
		"遊玩時間：%d 分鐘" % int((float(d["playtime"]) + 1.0) / 60.0),
		"星星：%d / 18" % stars,
		"皮影殘片：%d / %d" % [d["fragments"].size(), Game.TOTAL_FRAGMENTS],
		"黑貓：%d / %d" % [d["cats"].size(), Game.TOTAL_CATS],
		"累計被發現：%d 次" % int(d["chases"]),
	]
	for s in stats:
		scroll.add_child(UIKit.label(s, 26, Color(1.0, 0.8, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	scroll.add_child(Control.new())
	for c in CREDITS:
		scroll.add_child(UIKit.label(c, 26, Color(0.85, 0.85, 0.9), HORIZONTAL_ALIGNMENT_CENTER))
	var btns := UIKit.hbox(20)
	btns.add_child(UIKit.button("返回燈籠城地圖", func(): Game.goto_select(), 300))
	btns.add_child(UIKit.button("返回主選單", func(): Game.goto_title(), 300))
	scroll.add_child(btns)
	scroll.position = Vector2((get_viewport_rect().size.x - 1200) * 0.5, get_viewport_rect().size.y)
	var skip := UIKit.label("按住空白鍵加速", 20, Color(0.6, 0.6, 0.65))
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.position = Vector2(-220, -40)
	add_child(skip)

func _process(delta: float) -> void:
	_t += delta
	(_bg.material as ShaderMaterial).set_shader_parameter("t", _t)
	var spd := _speed * (5.0 if Input.is_key_pressed(KEY_SPACE) else 1.0)
	var vp := get_viewport_rect().size
	scroll.position.x = (vp.x - scroll.size.x) * 0.5
	var min_y := vp.y * 0.5 - scroll.size.y + 60.0
	if scroll.position.y > min_y:
		scroll.position.y -= spd * delta
