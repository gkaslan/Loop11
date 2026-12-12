extends CanvasLayer
## Autoload: PauseMenu. Esc (or P) pauses the game while you are playing.

const OPTIONS := ["Resume", "Settings", "Main Menu"]

var _open := false
var _in_settings := false
var _sel := 0
var _vs := Vector2(640, 352)
var _root: Control
var _title: Label
var _hint: Label
var _labels: Array[Label] = []
var _settings: SettingsPanel


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vs = get_viewport().get_visible_rect().size

	_root = Control.new()
	_root.size = _vs
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.01, 0.07, 0.82)
	dim.size = _vs
	_root.add_child(dim)

	_title = _make_label("PAUSED", _vs.y * 0.16, 28, Color.WHITE)
	for i in OPTIONS.size():
		_labels.append(_make_label("", _vs.y * 0.4 + i * 38.0, 20, Color.WHITE))
	_hint = _make_label("W/S: Choose     E: Confirm     Esc: Resume", _vs.y - 36.0, 9, Color(1, 1, 1, 0.6))

	_settings = SettingsPanel.new()
	_root.add_child(_settings)
	_settings.closed.connect(_on_settings_closed)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode

	if not _open:
		# Only while playing, and not during a dialogue, drop menu or finale
		if k in [KEY_ESCAPE, KEY_P] and GameState.running and not get_tree().paused:
			get_viewport().set_input_as_handled()
			_show()
		return

	get_viewport().set_input_as_handled()
	if _in_settings:
		_settings.handle_key(k)
		return
	if k in [KEY_ESCAPE, KEY_P]:
		_resume()
	elif k in [KEY_UP, KEY_W]:
		_sel = (_sel - 1 + OPTIONS.size()) % OPTIONS.size()
		_refresh()
	elif k in [KEY_DOWN, KEY_S]:
		_sel = (_sel + 1) % OPTIONS.size()
		_refresh()
	elif k in [KEY_E, KEY_ENTER, KEY_SPACE]:
		match OPTIONS[_sel]:
			"Resume":
				_resume()
			"Settings":
				_in_settings = true
				_set_main_visible(false)
				_settings.open()
			"Main Menu":
				_resume()
				GameState.running = false
				get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _show() -> void:
	_open = true
	_in_settings = false
	_sel = 0
	_root.visible = true
	_set_main_visible(true)
	_settings.visible = false
	get_tree().paused = true
	_refresh()


func _resume() -> void:
	_open = false
	_root.visible = false
	get_tree().paused = false


func _on_settings_closed() -> void:
	_in_settings = false
	_set_main_visible(true)


func _set_main_visible(v: bool) -> void:
	_title.visible = v
	_hint.visible = v
	for l in _labels:
		l.visible = v


func _refresh() -> void:
	for i in OPTIONS.size():
		_labels[i].text = "> %s <" % OPTIONS[i] if i == _sel else OPTIONS[i]
		_labels[i].modulate.a = 1.0 if i == _sel else 0.55


func _make_label(text: String, y: float, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = Vector2(0, y)
	l.size = Vector2(_vs.x, font_size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	_root.add_child(l)
	return l
