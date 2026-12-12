class_name SettingsPanel
extends Control
## Music and effects volume bars. Used by the main menu and the pause menu.
## The owner forwards key presses to handle_key(); "closed" is emitted on Esc / E.

signal closed

const NAMES := ["Music", "Effects"]
const SEGMENTS := 10

var _sel := 0
var _vs := Vector2(640, 352)
var _title: Label
var _hint: Label
var _labels: Array[Label] = []
var _bars: Array[Control] = []


func _ready() -> void:
	_vs = get_viewport_rect().size
	position = Vector2.ZERO
	size = _vs
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_title = _make_label("SETTINGS", _vs.y * 0.16, 22, Color.WHITE)
	for i in 2:
		var y := _vs.y * 0.38 + i * 64.0
		_labels.append(_make_label("", y, 18, Color.WHITE))
		var bar := Control.new()
		bar.position = Vector2(_vs.x / 2.0 - 110.0, y + 32.0)
		bar.size = Vector2(220, 12)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.draw.connect(_draw_bar.bind(i))
		add_child(bar)
		_bars.append(bar)
	_hint = _make_label("W/S: Choose     A/D: Change     Esc: Back", _vs.y - 36.0, 9, Color(1, 1, 1, 0.6))
	visible = false


func open() -> void:
	_sel = 0
	visible = true
	_refresh()


func handle_key(k: int) -> void:
	if k in [KEY_UP, KEY_W, KEY_DOWN, KEY_S]:
		_sel = 1 - _sel
	elif k in [KEY_LEFT, KEY_A]:
		_change(-0.1)
	elif k in [KEY_RIGHT, KEY_D]:
		_change(0.1)
	elif k in [KEY_ESCAPE, KEY_E, KEY_ENTER, KEY_SPACE]:
		visible = false
		closed.emit()
		return
	_refresh()


func _value(i: int) -> float:
	return Sfx.music_volume if i == 0 else Sfx.sfx_volume


func _change(delta: float) -> void:
	var v := snappedf(clampf(_value(_sel) + delta, 0.0, 1.0), 0.1)
	if _sel == 0:
		Sfx.set_music_volume(v)
	else:
		Sfx.set_sfx_volume(v)
		Sfx.play("pickup")   # a sample, so you can hear the effect volume


func _refresh() -> void:
	for i in 2:
		var chosen := i == _sel
		var text := "%s   %d%%" % [NAMES[i], roundi(_value(i) * 100.0)]
		_labels[i].text = "> %s <" % text if chosen else text
		_labels[i].modulate.a = 1.0 if chosen else 0.55
		_bars[i].queue_redraw()


func _draw_bar(i: int) -> void:
	var filled := roundi(_value(i) * SEGMENTS)
	var on_col := Color(1.0, 0.85, 0.35) if i == _sel else Color(0.8, 0.8, 0.9)
	for s in SEGMENTS:
		_bars[i].draw_rect(Rect2(s * 22.0, 0, 20, 12), on_col if s < filled else Color(1, 1, 1, 0.15))


func _make_label(text: String, y: float, font_size: int, color: Color) -> Label:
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
