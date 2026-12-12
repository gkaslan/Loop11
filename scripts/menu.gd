extends Control
## Title screen: Story / How to Play / Play (then Select Difficulty)

const STORY_PAGES := [
	"Hollow Manor.\nThe Bureau lost contact with Dr. Marlowe 300 days ago.\nYou were sent to shut down his machine: the Anomaly Core.\n\n[E] Next",
	"Every loop lasts a few minutes, and each one is shorter than the last.\nWhat you carry stays with you.\nAfter eleven loops, the Core tears the universe apart.\n\n[E] Next",
	"Your past selves are not gone.\nThey repeat everything you did.\nMaybe they can help you.\n\n[E] Back",
]
const HOW_TO := [
	"HOW TO PLAY\n\nWASD / Arrows: Move\nE: Interact, pick up, talk\nHold R: Restart the loop\nH: Hint (the lightbulb)\nEsc / P: Pause and settings\nF11: Fullscreen\n\nItems and progress stay with you between loops.\nYour past selves repeat what you did.\n\n[E] Back",
]
const OPTIONS := ["Story", "How to Play", "Settings", "Play"]
const DIFFS := ["normal", "hard"]
const DIFF_NAMES := {"normal": "Normal", "hard": "Hard"}
const DIFF_NOTES := {
	"normal": "Recommended for your first run.",
	"hard": "For players who know the mansion.",
}

var _sel := 3                # Play is selected at the start
var _settings: SettingsPanel
var _knob: Control
var _knob_level := 0.0   # animated 0..11
var _dsel := 0
var _mode := "menu"          # menu, pages, difficulty
var _pages: Array = STORY_PAGES
var _page := 0
var _vs := Vector2(640, 352)
var _glow: TextureRect
var _title: Label
var _subtitle: Label
var _hint: Label
var _body: Label
var _option_labels: Array[Label] = []
var _diff_title: Label
var _diff_names: Array[Label] = []
var _diff_descs: Array[Label] = []
var _diff_hint: Label
var _menu_nodes: Array = []
var _diff_nodes: Array = []


func _ready() -> void:
	GameState.running = false   # no timer or HUD on the menu
	_vs = get_viewport_rect().size
	position = Vector2.ZERO
	size = _vs

	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.03, 0.11)
	bg.size = _vs
	add_child(bg)

	# Purple circle that fades out toward the edge
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.6, 0.28, 0.9, 0.95), Color(0.36, 0.16, 0.62, 0.4), Color(0.2, 0.08, 0.35, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_glow = TextureRect.new()
	_glow.texture = tex
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.size = Vector2(_vs.y * 1.7, _vs.y * 1.7)
	_glow.position = (_vs - _glow.size) / 2.0
	add_child(_glow)

	# Main menu
	_title = _centered_label("LOOP 11", _vs.y * 0.2, 44, Color.WHITE)
	_subtitle = _centered_label("Cranked to 11", _vs.y * 0.2 + 54.0, 12, Color(0.85, 0.7, 1.0))
	for i in OPTIONS.size():
		_option_labels.append(_centered_label("", _vs.y * 0.48 + i * 32.0, 20, Color.WHITE))
	_hint = _centered_label("WASD / Arrows: Move     E: Interact     Hold R: Restart the loop",
		_vs.y - 36.0, 9, Color(1, 1, 1, 0.6))

	# Dial next to the title: it turns up to 11 when the menu opens
	_knob = Control.new()
	_knob.position = Vector2(_vs.x * 0.5 + 150.0, _vs.y * 0.2 - 4.0)
	_knob.size = Vector2(100, 100)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.draw.connect(_draw_knob)
	add_child(_knob)
	_menu_nodes = [_title, _subtitle, _hint, _knob] + _option_labels

	_subtitle.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_property(self, "_knob_level", 11.0, 1.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_subtitle, "modulate:a", 1.0, 0.5)   # "Cranked to 11" appears

	# Pages (story / how to play)
	_body = _centered_label("", 0.0, 15, Color.WHITE)
	_body.size = _vs

	# Select difficulty
	_diff_title = _centered_label("SELECT DIFFICULTY", _vs.y * 0.14, 22, Color.WHITE)
	for i in DIFFS.size():
		var y := _vs.y * 0.34 + i * 84.0
		var d: Dictionary = GameState.DIFFICULTIES[DIFFS[i]]
		_diff_names.append(_centered_label("", y, 20, Color.WHITE))
		var desc := _centered_label("Loop 1 lasts %s. Each next loop gets the time you had left,\nminus %d seconds. %s Shortest loop: %s." % [
			_fmt(d["start"]), int(d["step"]), DIFF_NOTES[DIFFS[i]], _fmt(d["min"])], y + 28.0, 10, Color(0.88, 0.78, 1.0))
		desc.size = Vector2(_vs.x, 36.0)
		_diff_descs.append(desc)
	_diff_hint = _centered_label("W/S: Choose     E: Start     Esc: Back", _vs.y - 36.0, 9, Color(1, 1, 1, 0.6))
	_diff_nodes = [_diff_title, _diff_hint] + _diff_names + _diff_descs

	_settings = SettingsPanel.new()
	add_child(_settings)
	_settings.closed.connect(_show_menu)

	_show_menu()


func _process(_delta: float) -> void:
	_glow.modulate.a = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 1000.0 * 1.2)
	_knob.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	var k: int = event.physical_keycode
	var confirm := k in [KEY_E, KEY_ENTER, KEY_SPACE]
	var up := k in [KEY_UP, KEY_W]
	var down := k in [KEY_DOWN, KEY_S]

	match _mode:
		"pages":
			if k == KEY_ESCAPE:
				_show_menu()
			elif confirm:
				_page += 1
				if _page >= _pages.size():
					_show_menu()
				else:
					_body.text = _pages[_page]
		"settings":
			_settings.handle_key(k)
		"difficulty":
			if k == KEY_ESCAPE:
				_show_menu()
			elif up or down:
				_dsel = (_dsel + 1) % DIFFS.size()
				_refresh_difficulty()
			elif confirm:
				GameState.difficulty = DIFFS[_dsel]
				GameState.reset_game()
		_:
			if up:
				_sel = (_sel - 1 + OPTIONS.size()) % OPTIONS.size()
				_refresh_options()
			elif down:
				_sel = (_sel + 1) % OPTIONS.size()
				_refresh_options()
			elif confirm:
				match OPTIONS[_sel]:
					"Story":
						_show_pages(STORY_PAGES)
					"How to Play":
						_show_pages(HOW_TO)
					"Settings":
						_mode = "settings"
						_show_only([])
						_settings.open()
					_:
						_show_difficulty()


func _draw_knob() -> void:
	var c := Vector2(50, 50)
	var ms := float(Time.get_ticks_msec())
	var level := _knob_level
	if level > 10.5:   # at 11 the needle trembles
		level += 0.06 * sin(ms / 35.0)
	_knob.draw_circle(c, 34.0, Color(0, 0, 0, 0.55))
	var rim := Color(1.0, 0.3, 0.3, 0.9) if level > 10.5 else Color(1, 1, 1, 0.5)
	_knob.draw_arc(c, 34.0, 0.0, TAU, 48, rim, 2.0)
	for i in range(12):
		var a := deg_to_rad(135.0 + 270.0 * i / 11.0)
		var col := Color(1, 1, 1, 0.35)
		if i <= level:
			col = Color(1.0, 0.3, 0.3) if i == 11 else Color(1.0, 0.85, 0.35)
		_knob.draw_line(c + Vector2.from_angle(a) * 38.0, c + Vector2.from_angle(a) * 46.0, col, 2.0)
		if i >= 1:   # numbers 1 to 11 next to the ticks
			_knob.draw_string(ThemeDB.fallback_font, c + Vector2.from_angle(a) * 56.0 + Vector2(-10, 3),
				str(i), HORIZONTAL_ALIGNMENT_CENTER, 20, 9, col)
	var pa := deg_to_rad(135.0 + 270.0 * level / 11.0)
	_knob.draw_line(c, c + Vector2.from_angle(pa) * 27.0, Color(1.0, 0.85, 0.35), 3.0)
	_knob.draw_circle(c, 4.0, Color(1.0, 0.85, 0.35))


func _show_only(group: Array) -> void:
	for n in _menu_nodes + _diff_nodes + [_body]:
		n.visible = group.has(n)

func _show_menu() -> void:
	_mode = "menu"
	_settings.visible = false
	_show_only(_menu_nodes)
	_refresh_options()

func _show_pages(pages: Array) -> void:
	_mode = "pages"
	_pages = pages
	_page = 0
	_show_only([_body])
	_body.text = _pages[0]

func _show_difficulty() -> void:
	_mode = "difficulty"
	_dsel = 0
	_show_only(_diff_nodes)
	_refresh_difficulty()

func _refresh_options() -> void:
	for i in OPTIONS.size():
		var l := _option_labels[i]
		l.text = "> %s <" % OPTIONS[i] if i == _sel else OPTIONS[i]
		l.modulate.a = 1.0 if i == _sel else 0.55

func _refresh_difficulty() -> void:
	for i in DIFFS.size():
		var chosen := i == _dsel
		_diff_names[i].text = "> %s <" % DIFF_NAMES[DIFFS[i]] if chosen else DIFF_NAMES[DIFFS[i]]
		_diff_names[i].modulate.a = 1.0 if chosen else 0.55
		_diff_descs[i].modulate.a = 1.0 if chosen else 0.45


func _fmt(seconds: float) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), int(seconds) % 60]


## A label that spans the whole width, with the text centered in it
func _centered_label(text: String, y: float, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(_vs.x, font_size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l
