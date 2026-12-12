extends Control
## Ending screens: saved / collapsed / cranked

const ENDINGS := {
	"saved": {
		"title": "TIMELINE REPAIRED",
		"color": Color(0.5, 1.0, 0.7),
		"lines": [
			"You turned the Core down.",
			"Dr. Marlowe's last day finally ends.",
			"The morning comes.",
		],
	},
	"collapsed": {
		"title": "THE UNIVERSE COLLAPSED",
		"color": Color(1.0, 0.35, 0.35),
		"lines": [
			"Eleven loops were not enough.",
			"You kept the day alive until it broke.",
		],
	},
	"exploded": {
		"title": "THE CORE EXPLODED",
		"color": Color(1.0, 0.55, 0.2),
		"lines": [
			"You hesitated.",
			"The Core could not wait any longer.",
			"Hollow Manor, the town, the morning... gone in white light.",
		],
	},
	"cranked": {
		"title": "CRANKED TO 11",
		"color": Color(1.0, 0.85, 0.35),
		"lines": [
			"You turned it up. One more day.",
			"The coat. The hat. The red scarf.",
			"Somewhere, a stranger arrives at Hollow Manor...",
			"and the loop begins again.",
		],
	},
}

var _can_continue := false
var _vs := Vector2(640, 352)


func _ready() -> void:
	_vs = get_viewport_rect().size
	position = Vector2.ZERO
	size = _vs
	var data: Dictionary = ENDINGS.get(GameState.ending, ENDINGS["collapsed"])
	var col: Color = data["color"]

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.04)
	bg.size = _vs
	add_child(bg)

	# Soft glow in the ending's colour
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	grad.colors = PackedColorArray([Color(col, 0.35), Color(col, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var glow := TextureRect.new()
	glow.texture = tex
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.size = Vector2(_vs.y * 1.8, _vs.y * 1.8)
	glow.position = (_vs - glow.size) / 2.0
	add_child(glow)

	var labels: Array[Label] = []
	labels.append(_line(data["title"], _vs.y * 0.16, 30, col))
	var y := _vs.y * 0.38
	for text in data["lines"]:
		labels.append(_line(text, y, 13, Color.WHITE))
		y += 24.0
	labels.append(_line(_stats(), y + 14.0, 11, Color(1, 1, 1, 0.65)))
	labels.append(_line("[E] Menu", _vs.y - 40.0, 11, Color(1, 1, 1, 0.8)))

	# Reveal one line at a time
	for l in labels:
		l.modulate.a = 0.0
	var tween := create_tween()
	for l in labels:
		tween.tween_property(l, "modulate:a", 1.0, 0.7)
		tween.tween_interval(0.35)
	get_tree().create_timer(3.0).timeout.connect(func(): _can_continue = true)   # can skip after 3 s


func _stats() -> String:
	match GameState.ending:
		"saved":
			var rank := "Survivor"
			if GameState.cycle <= 4:
				rank = "Time Master"
			elif GameState.cycle <= 8:
				rank = "Investigator"
			return "Loops used: %d / %d     Rank: %s" % [GameState.cycle, GameState.MAX_CYCLES, rank]
		"cranked":
			return "Hollow Manor has a new keeper."
	return "Loops used: %d / %d" % [GameState.cycle, GameState.MAX_CYCLES]


func _line(text: String, y: float, font_size: int, color: Color) -> Label:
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


func _unhandled_input(event: InputEvent) -> void:
	if _can_continue and event is InputEventKey and event.pressed \
			and not event.echo and event.physical_keycode == KEY_E:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
