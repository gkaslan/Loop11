extends Node2D

const ROOM_SIZE := Vector2(640, 352)
const BORDER: Array[Rect2] = [
	Rect2(0, 0, 640, 32), Rect2(0, 320, 640, 32),
	Rect2(0, 0, 32, 352), Rect2(608, 0, 32, 352),
]
const DIVIDER: Array[Rect2] = [
	Rect2(352, 32, 32, 128), Rect2(352, 192, 32, 128),
]

@export var divider := true
@export var floor_color := Color(0.16, 0.14, 0.22)
@export var wall_color := Color(0.32, 0.28, 0.42)

var _walls: Array[Rect2] = []


func _ready() -> void:
	_walls.append_array(BORDER)
	if divider:
		_walls.append_array(DIVIDER)

	for rect in _walls:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		var shape := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = rect.size
		shape.shape = rs
		shape.position = rect.position + rect.size / 2.0
		body.add_child(shape)
		add_child(body)

	var cam := get_node_or_null("Player/Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = int(ROOM_SIZE.x)
		cam.limit_bottom = int(ROOM_SIZE.y)

	if GameState.next_spawn != "":
		var marker := get_node_or_null(GameState.next_spawn) as Node2D
		var player := get_node_or_null("Player") as Node2D
		if marker and player:
			player.global_position = marker.global_position
		GameState.next_spawn = ""

	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), floor_color)
	for x in range(0, 641, 32):
		draw_line(Vector2(x, 0), Vector2(x, 352), Color(1, 1, 1, 0.04))
	for y in range(0, 353, 32):
		draw_line(Vector2(0, y), Vector2(640, y), Color(1, 1, 1, 0.04))
	for rect in _walls:
		draw_rect(rect, wall_color)
		draw_rect(rect, wall_color.darkened(0.4), false, 2.0)
