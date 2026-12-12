extends Node2D
## Pressure plate. Active while you OR an earlier version of you stands on it.
## While active it sets the temp flag "plate_active" (doors use Open Temp Flag).

@export var plate_size := Vector2(48, 48)
@export var flag_name := "plate_active"

var _active := false
var _ghosts: Node
var _hold := 0.0   # stays active a moment after the last foot leaves (no flicker)


func _ready() -> void:
	_ghosts = get_node_or_null("/root/Ghosts")
	if _ghosts == null:
		_ghosts = get_node_or_null("/root/Ghost")   # in case the autoload was named Ghost
	if _ghosts == null:
		push_warning("plate.gd: autoload 'Ghosts' is missing (Project Settings > Globals)")


func _physics_process(delta: float) -> void:
	var rect := Rect2(global_position - plate_size / 2.0, plate_size)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var now: bool = (player != null and rect.has_point(player.global_position)) \
			or (_ghosts != null and _ghosts.ghost_in_rect(rect))
	if now:
		_hold = 0.3
	elif _hold > 0.0:
		_hold -= delta
		now = true
	if now != _active:
		_active = now
		print("plate ", "ON" if now else "OFF", "  loop ", GameState.cycle)
		if _active:
			GameState.set_temp_flag(flag_name)
		else:
			GameState.clear_temp_flag(flag_name)
		queue_redraw()


func _draw() -> void:
	var col := Color(0.4, 1.0, 0.6) if _active else Color(0.55, 0.55, 0.65)
	var r := Rect2(-plate_size / 2.0, plate_size)
	draw_rect(r, Color(col, 0.35))
	draw_rect(r, col, false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(-30, 4), "PLATE", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, col)
