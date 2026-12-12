class_name Interactable
extends StaticBody2D

signal interacted

@export var display_name := "Object"
@export var prompt := "Interact"          # empty = player can't interact
@export var color := Color(0.4, 0.7, 0.9)
@export var size := Vector2(32, 32)
@export var texture: Texture2D            # picture instead of the coloured box
@export var opened_texture: Texture2D     # picture shown once Sets Flag / Open Flag / Open Temp Flag is on
@export var texture_scale := 1.0          # 2.0 draws the picture twice as big
@export var message := ""
@export var interact_distance := 10.0
@export var give_item: ItemData           # if set, this object is a pickup
@export_group("Flags")
@export var requires_flag := ""
@export var locked_message := "It doesn't respond..."
@export var sets_flag := ""
@export var open_flag := ""
@export_group("Items and Doors")
@export var required_item := ""
@export var missing_item_message := "You need something for this..."
@export var consume_item := false
@export var target_room := ""             # scene path; makes this a door
@export var target_spawn := ""            # Marker2D name in the target room
@export_group("Loop Locks")
@export var sets_temp_flag := ""          # set when this item is picked up
@export var blocked_temp_flag := ""       # sealed while this is set
@export var shown_while_temp_flag := ""   # hidden and unusable unless this temp flag is set
@export var stays_solid := false          # keep the collision even when open
@export var open_temp_flag := ""          # open (walk-through) while this is set, e.g. plate_active
@export_group("Dialogue")
@export var speaker := ""
@export var story_once := false           # story object can only be used once (needs Sets Flag)
@export var story_id := ""                # text from story.gd, changes with the loop
@export var dialogue_lines: PackedStringArray = []
@export var repeat_lines: PackedStringArray = []
@export_group("Demo")
@export var toggle_temporary := false
@export var drifts := false               # moves a bit from loop 3 on

var _player_near := false
var _open_state := false
var _temp_on := false
var _gone := false
var _label: Label
var _collision: CollisionShape2D


func _ready() -> void:
	add_to_group("interactables")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if drifts and GameState.cycle >= 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([GameState.cycle, name])
		var amount := 32.0 * GameState.chaos()
		position += Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * amount

	if give_item:
		z_index = 1   # pickups are drawn above props
		color = give_item.color
		display_name = give_item.display_name
		if give_item.icon:
			texture = give_item.icon
		if prompt == "Interact":
			prompt = "Pick up"

	_collision = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	_collision.shape = shape
	if give_item:
		_collision.disabled = true   # pickups are not solid
	add_child(_collision)

	var zone := Area2D.new()
	zone.collision_layer = 0
	zone.collision_mask = 1
	var zone_col := CollisionShape2D.new()
	var zone_shape := RectangleShape2D.new()
	zone_shape.size = size + Vector2(interact_distance, interact_distance) * 2.0
	zone_col.shape = zone_shape
	zone.add_child(zone_col)
	add_child(zone)
	zone.body_entered.connect(_on_body_entered)
	zone.body_exited.connect(_on_body_exited)

	_label = Label.new()
	_label.text = "%s [E]" % prompt
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(160, 16)
	_label.position = Vector2(-80, -size.y / 2.0 - 26)
	_label.add_theme_font_size_override("font_size", 9)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 3)
	_label.visible = false
	add_child(_label)

	GameState.flag_changed.connect(_on_flag_changed)
	GameState.item_picked.connect(_on_item_picked)

	if give_item and GameState.has_item(give_item.id):
		_remove_pickup()
	_refresh()
	if shown_while_temp_flag != "" and not _gone:
		hide()


## Doors that follow a temp flag are re-checked every frame, so they can't get stuck
func _physics_process(_delta: float) -> void:
	if shown_while_temp_flag != "" and not _gone:
		visible = GameState.has_temp_flag(shown_while_temp_flag)
	if open_temp_flag == "":
		return
	var now := _is_open()
	if now != _open_state:
		_open_state = now
		_refresh()
	# an open passage has nothing to interact with
	_label.visible = _player_near and not now and not _gone


func _on_body_entered(body: Node) -> void:
	if _gone:
		return
	if body is CharacterBody2D and prompt != "":
		_player_near = true
		_label.visible = true
		queue_redraw()

func _on_body_exited(body: Node) -> void:
	if body is CharacterBody2D:
		_player_near = false
		_label.visible = false
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if _player_near and event is InputEventKey and event.pressed \
			and not event.echo and event.physical_keycode == KEY_E \
			and not (open_temp_flag != "" and _is_open()) and _is_usable() and _is_closest():
		get_viewport().set_input_as_handled()
		interact()


## Only the nearest object reacts to E (a big object must not steal the press)
func _is_usable() -> bool:
	return shown_while_temp_flag == "" or GameState.has_temp_flag(shown_while_temp_flag)


func _is_closest() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return true
	var mine := _pick_distance(player)
	for other in get_tree().get_nodes_in_group("interactables"):
		if other != self and other._player_near and not other._gone and other.is_visible_in_tree() \
				and not (other.open_temp_flag != "" and other._is_open()) \
				and other._pick_distance(player) < mine:
			return false
	return true


## Distance used to decide who gets the E press. Pickups win ties.
func _pick_distance(player: Node2D) -> float:
	return global_position.distance_to(player.global_position) - (16.0 if give_item else 0.0)


func interact() -> void:
	if _gone:
		return
	if _is_sealed():
		GameState.message.emit("The door is sealed. Hold R to restart the loop.")
		return
	if requires_flag != "" and not GameState.has_flag(requires_flag):
		GameState.message.emit(locked_message)
		return

	if give_item:
		if not GameState.add_item(give_item):
			GameState.request_drop(give_item)
			return
		GameState.message.emit("Picked up %s" % give_item.display_name)
		_remove_pickup()
		interacted.emit()
		return

	if required_item != "" and (story_id != "" or not dialogue_lines.is_empty()) \
			and not GameState.has_item(required_item):
		GameState.message.emit(missing_item_message)
		return

	if story_id != "":
		if story_once and sets_flag != "" and GameState.has_flag(sets_flag):
			GameState.message.emit("Nothing else here.")
			return
		if required_item != "" and not GameState.has_item(required_item):
			GameState.message.emit(missing_item_message)
			return
		var story_lines := Story.lines(story_id, GameState.cycle)
		if not story_lines.is_empty():
			GameState.start_dialogue(speaker, story_lines, sets_flag)
			interacted.emit()
			return
		GameState.message.emit("(No story text for '%s'. Update story.gd)" % story_id)
		return

	if not dialogue_lines.is_empty():
		if sets_flag != "" and GameState.has_flag(sets_flag):
			if not repeat_lines.is_empty():
				GameState.start_dialogue(speaker, repeat_lines)
			else:
				GameState.message.emit("Already done.")
			return
		GameState.start_dialogue(speaker, dialogue_lines, sets_flag)
		interacted.emit()
		return

	if sets_flag != "" and GameState.has_flag(sets_flag):
		GameState.message.emit("Already done.")
		return
	if required_item != "" and not GameState.has_item(required_item):
		GameState.message.emit(missing_item_message)
		return
	if required_item != "" and consume_item:
		GameState.remove_item(required_item)
	if sets_flag != "":
		GameState.set_flag(sets_flag)

	if target_room != "":
		GameState.go_to_room(target_room, target_spawn)
		return

	if toggle_temporary:
		_temp_on = not _temp_on
	if message != "":
		GameState.message.emit(message)
	interacted.emit()
	queue_redraw()


func _remove_pickup() -> void:
	_gone = true
	_player_near = false
	if _label:
		_label.visible = false
	_collision.set_deferred("disabled", true)
	hide()

func _on_item_picked(item: ItemData) -> void:
	if give_item and item == give_item and not _gone:
		_remove_pickup()
		if sets_temp_flag != "":
			GameState.set_temp_flag(sets_temp_flag)
			GameState.message.emit.call_deferred("The door slams shut!")

func _on_flag_changed(_flag_name: String) -> void:
	_refresh()

func _is_open() -> bool:
	if open_temp_flag != "" and GameState.has_temp_flag(open_temp_flag):
		return true
	return open_flag != "" and GameState.has_flag(open_flag)

func _is_sealed() -> bool:
	return blocked_temp_flag != "" and GameState.has_temp_flag(blocked_temp_flag)

func _refresh() -> void:
	if not _gone and not give_item and not stays_solid:
		_collision.set_deferred("disabled", _is_open())
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-size / 2.0, size)
	var col := color
	if toggle_temporary and _temp_on:
		col = col.lightened(0.5)
	if sets_flag != "" and GameState.has_flag(sets_flag):
		col = col.darkened(0.45)
	if _is_sealed():
		col = Color(0.85, 0.15, 0.15)
	var tex := texture
	var is_on := (sets_flag != "" and GameState.has_flag(sets_flag)) or _is_open()
	if opened_texture and is_on:
		tex = opened_texture
	if tex:
		var tex_size := tex.get_size() * texture_scale
		draw_texture_rect(tex, Rect2(-tex_size / 2.0, tex_size), false)
	elif _is_open():
		draw_rect(r, Color(col, 0.18))
		draw_rect(r, Color(col, 0.6), false, 1.0)
	else:
		draw_rect(r, col)
		draw_rect(r, col.darkened(0.5), false, 2.0)
	if _player_near or prompt == "":
		draw_string(ThemeDB.fallback_font, Vector2(-60, -size.y / 2.0 - 4),
			display_name, HORIZONTAL_ALIGNMENT_CENTER, 120, 8)
