extends CanvasLayer
## Autoload: HUD

const BAR_WIDTH := 200.0
const KNOB_POS := Vector2(270, 66)
const SLOT := 24.0
const SLOT_GAP := 4.0
const SLOT_ORIGIN := Vector2(40, 322)

var _label: Label
var _objective: Label
var _bulb: Control
var _dial: Control
var _knob: Control
var _knob_label: Label
var _knob_level := 0.0   # animated 0..11
var _knob_time := 0.0
var _hint_box: ColorRect
var _hint_text: Label
var _hint_time := 0.0
var _hold_bg: ColorRect
var _hold_fill: ColorRect
var _toast: Label
var _toast_time := 0.0
var _item_nodes: Array[Control] = []
var _drop_panel: ColorRect
var _drop_label: Label
var _dlg_box: ColorRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_lines: PackedStringArray = []
var _dlg_index := 0
var _dlg_flag := ""
var _dlg_typing := false
var _dlg_progress := 0.0
var _dlg_opened_frame := -1


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS

	_label = _make_label(Vector2(40, 8), 10, Color.WHITE)
	_objective = _make_label(Vector2(170, 9), 9, Color(1, 0.9, 0.5))
	_objective.size = Vector2(420, 16)

	_hold_bg = _make_rect(self, Vector2(220, 306), Vector2(BAR_WIDTH + 4, 10), Color(0, 0, 0, 0.6))
	_hold_bg.visible = false
	_hold_fill = _make_rect(_hold_bg, Vector2(2, 2), Vector2(0, 6), Color(0.4, 0.9, 1.0))
	var hold_text := Label.new()
	hold_text.text = "Restarting loop..."
	hold_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hold_text.position = Vector2(-50, -18)
	hold_text.size = Vector2(BAR_WIDTH + 104, 16)
	hold_text.add_theme_font_size_override("font_size", 10)
	_hold_bg.add_child(hold_text)

	_toast = _make_label(Vector2(120, 285), 11, Color.WHITE)
	_toast.size = Vector2(400, 20)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0

	for i in GameState.INVENTORY_SLOTS:
		_make_rect(self, SLOT_ORIGIN + Vector2(i * (SLOT + SLOT_GAP), 0),
			Vector2(SLOT, SLOT), Color(0, 0, 0, 0.55))

	_drop_panel = _make_rect(self, Vector2.ZERO, Vector2(640, 352), Color(0, 0, 0, 0.8))
	_drop_panel.visible = false
	_drop_label = Label.new()
	_drop_label.position = Vector2(120, 70)
	_drop_label.size = Vector2(400, 220)
	_drop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_label.add_theme_font_size_override("font_size", 12)
	_drop_panel.add_child(_drop_label)

	_dlg_box = _make_rect(self, Vector2(40, 236), Vector2(560, 76), Color(0.05, 0.04, 0.1, 0.92))
	_dlg_box.visible = false
	_dlg_speaker = Label.new()
	_dlg_speaker.position = Vector2(10, 4)
	_dlg_speaker.add_theme_font_size_override("font_size", 11)
	_dlg_speaker.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_dlg_box.add_child(_dlg_speaker)
	_dlg_text = Label.new()
	_dlg_text.position = Vector2(10, 22)
	_dlg_text.size = Vector2(540, 48)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.add_theme_font_size_override("font_size", 12)
	_dlg_box.add_child(_dlg_text)
	var hint := Label.new()
	hint.text = "[E] Next"
	hint.position = Vector2(490, 58)
	hint.add_theme_font_size_override("font_size", 8)
	hint.modulate.a = 0.6
	_dlg_box.add_child(hint)

	# Big dial that turns up at the start of every loop
	_knob = Control.new()
	_knob.position = KNOB_POS
	_knob.size = Vector2(100, 100)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.visible = false
	_knob.draw.connect(_draw_knob)
	add_child(_knob)
	_knob_label = _make_label(Vector2(170, 172), 14, Color(1, 0.85, 0.35))
	_knob_label.size = Vector2(300, 22)
	_knob_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_knob_label.visible = false

	# Core level: 11 bars that fill up, one per loop
	_dial = Control.new()
	_dial.position = Vector2(40, 25)
	_dial.size = Vector2(132, 6)
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	add_child(_dial)

	# Lightbulb hint (press H)
	_bulb = Control.new()
	_bulb.position = Vector2(606, 6)
	_bulb.size = Vector2(20, 24)
	_bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bulb.draw.connect(_draw_bulb)
	add_child(_bulb)
	_make_label(Vector2(582, 10), 8, Color(1, 1, 1, 0.6)).text = "[H]"
	_hint_box = _make_rect(self, Vector2(330, 34), Vector2(280, 56), Color(0, 0, 0, 0.75))
	_hint_box.visible = false
	_hint_text = Label.new()
	_hint_text.position = Vector2(8, 6)
	_hint_text.size = Vector2(264, 44)
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.add_theme_font_size_override("font_size", 10)
	_hint_text.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	_hint_box.add_child(_hint_text)

	GameState.loop_started.connect(_on_loop_started)
	GameState.message.connect(_on_message)
	GameState.inventory_changed.connect(_rebuild_inventory)
	GameState.drop_requested.connect(_open_drop)
	GameState.dialogue_requested.connect(_open_dialogue)
	_rebuild_inventory()


func _process(delta: float) -> void:
	visible = GameState.running
	var t := maxf(GameState.time_left, 0.0)
	_label.text = "LOOP %d / %d   %02d:%02d" % [
		GameState.cycle, GameState.MAX_CYCLES, floori(t / 60.0), int(t) % 60]
	_objective.text = "OBJECTIVE: %s" % GameState.current_objective()

	_bulb.queue_redraw()
	_process_knob(delta)
	# the last loops: the clock burns red
	var urgency := clampf(float(GameState.cycle - 8) / 3.0, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
	_label.modulate = Color(1, 1.0 - urgency * pulse * 0.7, 1.0 - urgency * pulse * 0.7)
	_dial.queue_redraw()
	if _hint_box.visible:
		_hint_text.text = GameState.current_hint()
		_hint_time -= delta
		if _hint_time <= 0.0:
			_hint_box.visible = false

	var p := GameState.end_hold_progress
	_hold_bg.visible = p > 0.0
	_hold_fill.size = Vector2(BAR_WIDTH * p, 6)

	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.5, 0.0, 1.0)

	if _dlg_typing and _dlg_index < _dlg_lines.size():
		_dlg_progress += delta * 45.0
		_dlg_text.visible_characters = int(_dlg_progress)
		if int(_dlg_progress) >= _dlg_lines[_dlg_index].length():
			_dlg_typing = false
			_dlg_text.visible_characters = -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_H and not _dlg_box.visible and not _drop_panel.visible:
		_hint_box.visible = not _hint_box.visible
		_hint_time = 10.0
		return
	if _dlg_box.visible:
		if Engine.get_process_frames() == _dlg_opened_frame:
			return
		if event is InputEventKey and event.pressed and not event.echo \
				and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			_advance_dialogue()
		return

	if not _drop_panel.visible:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_close_drop()
		return
	var index: int = event.keycode - KEY_1
	if index < 0 or index >= GameState.inventory.size():
		return
	var dropped := GameState.drop_item_at(index)
	GameState.spawn_dropped_item(dropped)
	var pending := GameState.pending_item
	if GameState.add_item(pending):
		GameState.message.emit("Dropped %s, picked up %s" % [dropped.display_name, pending.display_name])
		_close_drop()
	else:
		_refresh_drop_text()


func _on_loop_started(level: int) -> void:
	_knob_level = float(level - 1)
	_knob_time = 2.4
	_knob.visible = true
	_knob_label.visible = true
	_knob_label.text = "CRANKED TO 11" if level >= GameState.MAX_CYCLES else "LEVEL %d" % level
	_knob_label.add_theme_color_override("font_color",
		Color(1.0, 0.3, 0.3) if level >= GameState.MAX_CYCLES else Color(1.0, 0.85, 0.35))
	# the knob turns up with a little overshoot
	var tween := create_tween()
	tween.tween_property(self, "_knob_level", float(level), 0.7) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process_knob(delta: float) -> void:
	if _knob_time <= 0.0:
		return
	_knob_time -= delta
	var alpha := clampf(_knob_time / 0.6, 0.0, 1.0)
	_knob.modulate.a = alpha
	_knob_label.modulate.a = alpha
	var shake := 2.0 if GameState.cycle >= GameState.MAX_CYCLES else 0.0
	_knob.position = KNOB_POS + Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_knob.queue_redraw()
	if _knob_time <= 0.0:
		_knob.visible = false
		_knob_label.visible = false


func _draw_knob() -> void:
	var c := Vector2(50, 50)
	_knob.draw_circle(c, 30.0, Color(0, 0, 0, 0.65))
	_knob.draw_arc(c, 30.0, 0.0, TAU, 48, Color(1, 1, 1, 0.5), 2.0)
	for i in range(12):
		var a := deg_to_rad(135.0 + 270.0 * i / 11.0)
		var col := Color(1, 1, 1, 0.45)
		if i <= _knob_level:
			col = Color(1.0, 0.3, 0.3) if i == 11 else Color(1.0, 0.85, 0.35)
		elif i == 11:
			col = Color(1.0, 0.3, 0.3, 0.7)
		_knob.draw_line(c + Vector2.from_angle(a) * 34.0, c + Vector2.from_angle(a) * 42.0, col, 2.0)
		if i >= 1:   # numbers 1 to 11 next to the ticks
			_knob.draw_string(ThemeDB.fallback_font, c + Vector2.from_angle(a) * 52.0 + Vector2(-10, 3),
				str(i), HORIZONTAL_ALIGNMENT_CENTER, 20, 9, col)
	var pa := deg_to_rad(135.0 + 270.0 * _knob_level / 11.0)
	_knob.draw_line(c, c + Vector2.from_angle(pa) * 24.0, Color(1.0, 0.85, 0.35), 3.0)
	_knob.draw_circle(c, 4.0, Color(1.0, 0.85, 0.35))


func _draw_dial() -> void:
	for i in GameState.MAX_CYCLES:
		var hue := lerpf(0.33, 0.0, float(i) / float(GameState.MAX_CYCLES - 1))
		var col := Color.from_hsv(hue, 0.85, 1.0) if i < GameState.cycle else Color(1, 1, 1, 0.15)
		_dial.draw_rect(Rect2(i * 12, 0, 10, 5), col)


func _draw_bulb() -> void:
	var glow := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 400.0)
	_bulb.draw_circle(Vector2(10, 9), 8.0, Color(1.0, 0.85, 0.3, glow))
	_bulb.draw_rect(Rect2(6, 17, 8, 3), Color(0.7, 0.7, 0.75))
	_bulb.draw_rect(Rect2(7, 20, 6, 2), Color(0.5, 0.5, 0.55))


func _on_message(text: String) -> void:
	_toast.text = text
	_toast_time = 2.5
	_toast.modulate.a = 1.0


func _rebuild_inventory() -> void:
	for n in _item_nodes:
		n.queue_free()
	_item_nodes.clear()
	var slot := 0
	for item in GameState.inventory:
		var w := item.slot_size * SLOT + (item.slot_size - 1) * SLOT_GAP
		var r := _make_rect(self, SLOT_ORIGIN + Vector2(slot * (SLOT + SLOT_GAP) + 2, 2),
			Vector2(w - 4, SLOT - 4), item.color)
		if item.icon:
			r.color = Color.TRANSPARENT
			var pic := TextureRect.new()
			pic.texture = item.icon
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.size = r.size
			r.add_child(pic)
		var l := Label.new()
		l.text = item.display_name
		l.position = Vector2(-2, -14)
		l.add_theme_font_size_override("font_size", 8)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 3)
		r.add_child(l)
		_item_nodes.append(r)
		slot += item.slot_size


func _open_drop(_new_item: ItemData) -> void:
	_drop_panel.move_to_front()
	_drop_panel.visible = true
	get_tree().paused = true
	_refresh_drop_text()

func _refresh_drop_text() -> void:
	var pending := GameState.pending_item
	var text := "INVENTORY FULL\n\nNew item: %s (%d slot)\n" % [pending.display_name, pending.slot_size]
	text += "Press a number to drop an item, Esc to cancel\n\n"
	for i in GameState.inventory.size():
		var item := GameState.inventory[i]
		text += "[%d] %s (%d slot)\n" % [i + 1, item.display_name, item.slot_size]
	_drop_label.text = text

func _close_drop() -> void:
	_drop_panel.visible = false
	GameState.pending_item = null
	get_tree().paused = false


func _open_dialogue(speaker: String, lines: PackedStringArray, flag_to_set: String) -> void:
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_flag = flag_to_set
	_dlg_speaker.text = speaker
	_dlg_box.move_to_front()
	_dlg_box.visible = true
	_dlg_opened_frame = Engine.get_process_frames()
	get_tree().paused = true
	_show_dialogue_line()

func _show_dialogue_line() -> void:
	_dlg_text.text = _dlg_lines[_dlg_index]
	_dlg_text.visible_characters = 0
	_dlg_progress = 0.0
	_dlg_typing = true

func _advance_dialogue() -> void:
	if _dlg_typing:
		_dlg_text.visible_characters = -1
		_dlg_typing = false
		return
	_dlg_index += 1
	if _dlg_index < _dlg_lines.size():
		_show_dialogue_line()
		return
	_dlg_box.visible = false
	get_tree().paused = false
	if _dlg_flag != "":
		GameState.set_flag(_dlg_flag)


func _make_rect(parent: Node, pos: Vector2, rect_size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = rect_size
	r.color = color
	parent.add_child(r)
	return r

func _make_label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	add_child(l)
	return l
