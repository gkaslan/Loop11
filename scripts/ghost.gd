extends Node2D
## Echoes of your earlier loops (autoload: Ghosts)

const STEP := 0.1          # seconds between recorded positions
const FIRST_CYCLE := 2     # ghosts appear from this loop on
const MAX_GHOSTS := 3      # only the last few loops are replayed

var _history: Array[Dictionary] = []   # finished loops, oldest first
var _current: Dictionary = {}
var _cycle := 1
var _sheet: Texture2D
var _offset := Vector2.ZERO
var _scale := Vector2.ONE


func _ready() -> void:
	z_index = 5   # draw above the room floor
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_start_recording()


func _start_recording() -> void:
	_cycle = GameState.cycle
	_current = {"cycle": _cycle, "pos": [], "room": [], "region": []}


func _elapsed() -> float:
	return maxf(GameState.cycle_duration - GameState.time_left, 0.0)


func _physics_process(_delta: float) -> void:
	queue_redraw()
	if not GameState.running:
		_history.clear()   # menu or ending: forget everything
		_start_recording()
		return

	if GameState.cycle != _cycle:    # a loop just ended
		_history.append(_current)
		if _history.size() > MAX_GHOSTS:
			_history.pop_front()
		_start_recording()
		return

	var player := get_tree().get_first_node_in_group("player") as Node2D
	var scene := get_tree().current_scene
	if player == null or scene == null:
		return

	var region := Rect2()
	var anim := player.get_node_or_null("Anim") as AnimatedSprite2D
	if anim:
		region = anim.region()
		_sheet = anim.sheet
		_offset = anim.position
		_scale = anim.scale

	var i := int(_elapsed() / STEP)
	while _current["pos"].size() <= i:
		_current["pos"].append(player.global_position)
		_current["room"].append(scene.scene_file_path)
		_current["region"].append(region)


## True if an earlier version of you is standing inside this rect right now
func ghost_in_rect(rect: Rect2) -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var i := int(_elapsed() / STEP)
	for rec in _history:
		var positions: Array = rec["pos"]
		var rooms: Array = rec["room"]
		if i < positions.size() and rooms[i] == scene.scene_file_path \
				and rect.has_point(positions[i]):
			return true
	return false


func _draw() -> void:
	if not GameState.running or GameState.cycle < FIRST_CYCLE:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return

	var f := _elapsed() / STEP
	var i := int(f)
	for n in _history.size():
		var rec := _history[n]
		var positions: Array = rec["pos"]
		var rooms: Array = rec["room"]
		# That loop was already over, or the old you was in another room
		if i >= positions.size() or rooms[i] != scene.scene_file_path:
			continue

		var p: Vector2 = positions[i]
		if i + 1 < positions.size() and rooms[i + 1] == rooms[i]:
			p = p.lerp(positions[i + 1], f - i)

		# Newer loops are brighter, with a slight flicker
		var alpha := 0.25 + 0.1 * n + 0.06 * sin(Time.get_ticks_msec() / 120.0 + n)
		var col := Color(0.5, 0.9, 1.0, alpha)
		var frame_rect: Rect2 = rec["region"][i]
		if _sheet and frame_rect.has_area():
			var size := frame_rect.size * _scale
			draw_texture_rect_region(_sheet, Rect2(p + _offset - size / 2.0, size), frame_rect, col)
		else:
			draw_circle(p + Vector2(0, -7), 6.0, col)
			draw_rect(Rect2(p + Vector2(-7, 0), Vector2(14, 13)), col)
		draw_string(ThemeDB.fallback_font, p + Vector2(-20, -17), "LOOP %d" % rec["cycle"],
			HORIZONTAL_ALIGNMENT_CENTER, 40, 7, col)
