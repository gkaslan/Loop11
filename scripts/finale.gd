extends CanvasLayer
## The final scene: a short cutscene, then a timed choice.
## The tree is paused the whole time, so none of this costs loop time.

const CHOICE_TIME := 15.0   # seconds to decide before the Core explodes
const CUTSCENE := [
	"You slot the last fuse into place.\nThe Anomaly Core wakes up.",
	"The mansion goes silent.\nEvery clock stops at the same second.",
	"Three hundred days. Eleven loops.\nA voice in your head: \"one more day.\"",
	"It was never Marlowe's voice.\nIt was yours.",
	"Two choices remain.\nThe clock is ticking.",
]
const NAMES := ["CRANK TO 11", "SHUT DOWN THE CORE"]
const DESCS := [
	"Turn the Core past its limit.\nTime freezes and the world is spared,\nbut you relive this day forever.\nYou become the next Marlowe.",
	"Switch the Core off for good.\nThe loop ends and the morning comes.\nThe universe is saved,\nbut Marlowe's last day is gone.",
]
const KEYS := ["[A] / [<-]", "[D] / [->]"]
const COLORS := [Color(1.0, 0.85, 0.35), Color(0.5, 1.0, 0.7)]

var _vs := Vector2(640, 352)
var _phase := "cutscene"
var _line := 0
var _time := 0.0
var _sel := -1               # 0 = left (crank), 1 = right (shut down)
var _fade: ColorRect
var _text: Label
var _hint: Label
var _panels: Array[ColorRect] = []
var _panel_names: Array[Label] = []
var _bar_l: ColorRect
var _bar_r: ColorRect
var _count: Label
var _choice_nodes: Array = []


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_vs = get_viewport().get_visible_rect().size

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.size = _vs
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.95, 0.8)

	_text = _label(self, "", _vs.y * 0.34, 15, Color.WHITE, 60.0)
	_hint = _label(self, "[E] Continue", _vs.y - 36.0, 10, Color(1, 1, 1, 0.6))
	_build_choice()
	_show_line()


func _build_choice() -> void:
	_choice_nodes.append(_label(self, "THE CORE IS WAITING", 24.0, 18, Color.WHITE))
	var half := _vs.x / 2.0
	for i in 2:
		var panel := ColorRect.new()
		panel.position = Vector2(24.0 if i == 0 else half + 16.0, 72.0)
		panel.size = Vector2(half - 40.0, 170.0)
		add_child(panel)
		_panels.append(panel)
		_choice_nodes.append(panel)
		_panel_names.append(_label(panel, NAMES[i], 22.0, 16, COLORS[i]))
		_label(panel, DESCS[i], 56.0, 11, Color.WHITE, 84.0)
		_label(panel, KEYS[i], 142.0, 10, Color(1, 1, 1, 0.6))

	# Time bar: both sides move toward the middle
	var strip := ColorRect.new()
	strip.color = Color(1, 1, 1, 0.08)
	strip.position = Vector2(0, _vs.y - 58.0)
	strip.size = Vector2(_vs.x, 14)
	add_child(strip)
	_choice_nodes.append(strip)
	_bar_l = ColorRect.new()
	_bar_l.position = strip.position
	_bar_l.size = Vector2(0, 14)
	add_child(_bar_l)
	_bar_r = ColorRect.new()
	_bar_r.position = Vector2(_vs.x, strip.position.y)
	_bar_r.size = Vector2(0, 14)
	add_child(_bar_r)
	_choice_nodes.append_array([_bar_l, _bar_r])
	_count = _label(self, "", _vs.y - 84.0, 16, Color.WHITE)
	_choice_nodes.append(_count)

	for n in _choice_nodes:
		n.visible = false


func _process(delta: float) -> void:
	if _phase != "choice":
		return
	_time += delta
	var p := clampf(_time / CHOICE_TIME, 0.0, 1.0)
	var w := p * _vs.x / 2.0
	_bar_l.size = Vector2(w, 14)
	_bar_r.size = Vector2(w, 14)
	_bar_r.position = Vector2(_vs.x - w, _bar_r.position.y)
	var col := Color.from_hsv(lerpf(0.13, 0.0, p), 0.9, 1.0)
	_bar_l.color = col
	_bar_r.color = col
	_count.text = "%d" % ceili(CHOICE_TIME - _time)
	_count.modulate = Color.WHITE if p < 0.7 else Color(1, 0.4, 0.4)
	if p >= 1.0:
		_resolve("exploded")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var k: int = event.physical_keycode
	var confirm := k in [KEY_E, KEY_ENTER, KEY_SPACE]

	if _phase == "cutscene":
		if confirm:
			_line += 1
			if _line >= CUTSCENE.size():
				_start_choice()
			else:
				_show_line()
	elif _phase == "choice":
		if k in [KEY_A, KEY_LEFT]:
			_sel = 0
			_refresh()
		elif k in [KEY_D, KEY_RIGHT]:
			_sel = 1
			_refresh()
		elif confirm and _sel >= 0:
			_resolve("cranked" if _sel == 0 else "saved")


func _show_line() -> void:
	_text.text = CUTSCENE[_line]
	_text.modulate.a = 0.0
	create_tween().tween_property(_text, "modulate:a", 1.0, 0.6)


func _start_choice() -> void:
	_phase = "choice"
	_text.visible = false
	_hint.text = "A / D: Choose     E: Confirm     Decide before the bars meet!"
	for n in _choice_nodes:
		n.visible = true
	_refresh()


func _refresh() -> void:
	for i in 2:
		var chosen := i == _sel
		_panels[i].color = Color(COLORS[i], 0.3 if chosen else 0.07)
		_panel_names[i].text = "> %s <" % NAMES[i] if chosen else NAMES[i]


func _resolve(ending_id: String) -> void:
	if _phase == "done":
		return
	_phase = "done"
	GameState.finish_game(ending_id)   # also un-pauses the game
	queue_free()


func _label(parent: Node, text: String, y: float, font_size: int, color: Color, height := -1.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	var width := _vs.x
	if parent is Control:
		width = (parent as Control).size.x
	l.size = Vector2(width, height if height > 0.0 else font_size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l
