extends CharacterBody2D

@export var speed := 110.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("player")

	# Only created if the scene doesn't already have them
	if find_children("*", "CollisionShape2D", false, false).is_empty():
		var col := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(16, 16)
		col.shape = rs
		add_child(col)
	if get_node_or_null("Camera2D") == null:
		var cam := Camera2D.new()
		cam.name = "Camera2D"
		add_child(cam)


func _physics_process(_delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		dir.y += 1.0
	velocity = dir.normalized() * speed * (1.0 + 0.03 * (GameState.cycle - 1))   # faster every loop
	move_and_slide()


# Placeholder square until the walk animation is set up
func _draw() -> void:
	var anim := get_node_or_null("Anim") as AnimatedSprite2D
	if anim == null or anim.get("sheet") == null:
		draw_rect(Rect2(-8, -8, 16, 16), Color(0.9, 0.9, 0.9))
