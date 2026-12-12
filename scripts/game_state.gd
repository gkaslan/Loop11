extends Node
## Autoload: GameState

signal flag_changed(flag_name: String)
signal message(text: String)
signal inventory_changed
signal item_picked(item: ItemData)
signal drop_requested(item: ItemData)
signal dialogue_requested(speaker: String, lines: PackedStringArray, flag_to_set: String)
signal cycle_ended(cycle: int)
signal loop_started(level: int)   # a new loop begins (also loop 1)

const MAX_CYCLES := 11
const INVENTORY_SLOTS := 4
const HOLD_TO_END := 1.7
# Loop 1 lasts "start" seconds. Every next loop lasts the time you had LEFT when
# the previous loop ended, minus "step" seconds (never below "min").
# So ending a loop early keeps more time for the next one.
const DIFFICULTIES := {
	"normal": {"start": 210.0, "step": 15.0, "min": 45.0},
	"hard": {"start": 135.0, "step": 20.0, "min": 30.0},
}
const START_ROOM := "res://scenes/rooms/room.tscn"
const ENDING_SCENE := "res://scenes/ending.tscn"

const OBJECTIVES := [
	{"done_flag": "guard_talked", "text": "Talk to the guard",
		"hint": "The guard stands in the left half of the room. Walk up to him and press E."},
	{"done_flag": "garage_open", "text": "Use the security panel to open the garage",
		"hint": "The Security Panel opens the garage door. Stand next to it and press E."},
	{"done_flag": "generator_on", "text": "Start the generator. It needs a battery.",
		"hint": "The battery is in the Security Room. Flip the power switch, then use the key. Careful: taking the battery seals the room until the loop restarts."},
	{"done_flag": "generator_charged", "text": "The generator is charging. Restart the loop.",
		"hint": "The generator needs one full loop to charge. Hold R to restart. You keep what you carry."},
	{"done_flag": "fuse_in", "text": "The Core needs a fuse. The vault door needs two of you.",
		"hint": "Toolbox opens the fuse box. The fuse is in the vault. Stand on the plate, end the loop, and let your past self hold the door open."},
	{"done_flag": "finale_start", "text": "Use the Anomaly Core in the garage",
		"hint": "Everything is ready. Go to the Anomaly Core and press E. You will have to choose."},
]

const CHAOS_LINES := {
	2: "The air feels... off.",
	3: "Something has moved.",
	5: "You hear footsteps. Your own.",
	7: "Reality is cracking.",
	9: "The walls refuse to stay put.",
	11: "Everything is turned up to eleven.",
}

var difficulty := "normal"   # set on the menu
var cycle_duration := 240.0
var cycle := 1
var time_left := 240.0
var running := true
var ending := ""            # "collapsed" or "saved"
var next_spawn := ""        # Marker2D name in the next room
var flags := {}             # permanent
var temp_flags := {}        # cleared when the loop restarts
var inventory: Array[ItemData] = []
var pending_item: ItemData
var end_hold_progress := 0.0
var _hold_time := 0.0
var _hold_locked := false   # R must be released before the next hold


func _process(delta: float) -> void:
	if not running:
		return
	time_left -= delta

	if not Input.is_physical_key_pressed(KEY_R):
		_hold_locked = false
		_hold_time = 0.0
	elif not _hold_locked:
		_hold_time += delta
	end_hold_progress = clampf(_hold_time / HOLD_TO_END, 0.0, 1.0)

	if time_left <= 0.0 or end_hold_progress >= 1.0:
		end_cycle()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1:
				time_left = minf(time_left, 10.0)   # debug, delete before release
			KEY_F3:
				end_cycle()                          # debug, delete before release
			KEY_F11:
				var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(
					DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


# --- Loop ----------------------------------------------------------------------

func end_cycle() -> void:
	if not running:
		return
	var next_duration := next_duration_after(time_left)
	temp_flags.clear()
	if has_flag("generator_on"):
		set_flag("generator_charged")
	if cycle >= MAX_CYCLES:
		finish_game("collapsed")
		return
	cycle += 1
	_reset_timer(next_duration)
	cycle_ended.emit(cycle)
	if CHAOS_LINES.has(cycle):
		message.emit(CHAOS_LINES[cycle])
	loop_started.emit(cycle)
	next_spawn = ""
	get_tree().paused = false
	get_tree().change_scene_to_file(START_ROOM)

func start_duration() -> float:
	return DIFFICULTIES[difficulty]["start"]

## Next loop = time left when this one ended, minus "step" (but not below "min")
func next_duration_after(left: float) -> float:
	var d: Dictionary = DIFFICULTIES[difficulty]
	return maxf(maxf(left, 0.0) - d["step"], d["min"])

func _reset_timer(duration: float) -> void:
	cycle_duration = duration
	time_left = duration
	_hold_time = 0.0
	_hold_locked = true
	end_hold_progress = 0.0

## 0.08 (loop 1) to 1.0 (loop 11)
func chaos() -> float:
	return lerpf(0.08, 1.0, float(cycle - 1) / float(MAX_CYCLES - 1))


# --- Flags ---------------------------------------------------------------------

func has_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

func set_flag(flag_name: String) -> void:
	if has_flag(flag_name):
		return
	flags[flag_name] = true
	print("flag set: ", flag_name)
	flag_changed.emit(flag_name)
	if flag_name == "finale_start":
		start_finale()
	if flag_name == "anomaly_cranked":
		get_tree().create_timer(1.5).timeout.connect(finish_game.bind("cranked"))
	if flag_name == "anomaly_fixed":
		get_tree().create_timer(1.5).timeout.connect(finish_game.bind("saved"))

func set_temp_flag(flag_name: String) -> void:
	temp_flags[flag_name] = true
	flag_changed.emit(flag_name)

func clear_temp_flag(flag_name: String) -> void:
	if temp_flags.erase(flag_name):
		flag_changed.emit(flag_name)

func has_temp_flag(flag_name: String) -> bool:
	return temp_flags.has(flag_name)

func current_hint() -> String:
	if has_temp_flag("security_locked"):
		return "The door is sealed. Hold R to restart the loop. You keep the battery."
	for o in OBJECTIVES:
		if not has_flag(o["done_flag"]):
			return o["hint"]
	return "Nothing left to do here."

func _same_id(a: String, b: String) -> bool:
	return a.strip_edges().to_lower() == b.strip_edges().to_lower()

func current_objective() -> String:
	if has_temp_flag("security_locked"):
		return "The door is sealed. Hold R to restart the loop."
	for o in OBJECTIVES:
		if not has_flag(o["done_flag"]):
			return o["text"]
	return "Find the source of the anomaly"


# --- Inventory -----------------------------------------------------------------

func has_item(id: String) -> bool:
	for item in inventory:
		if _same_id(item.id, id) or _same_id(item.display_name, id):
			return true
	return false

func add_item(item: ItemData) -> bool:
	var used := 0
	for i in inventory:
		used += i.slot_size
	if used + item.slot_size > INVENTORY_SLOTS:
		return false
	inventory.append(item)
	inventory_changed.emit()
	item_picked.emit(item)
	return true

func remove_item(id: String) -> void:
	for i in inventory.size():
		if _same_id(inventory[i].id, id) or _same_id(inventory[i].display_name, id):
			inventory.remove_at(i)
			inventory_changed.emit()
			return

func request_drop(item: ItemData) -> void:
	pending_item = item
	drop_requested.emit(item)

func drop_item_at(index: int) -> ItemData:
	var item := inventory[index]
	inventory.remove_at(index)
	inventory_changed.emit()
	return item

func spawn_dropped_item(item: ItemData) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var scene := load("res://scenes/interactable.tscn") as PackedScene
	var pickup = scene.instantiate()
	pickup.give_item = item
	pickup.size = Vector2(16, 16)
	var offset := Vector2(0, 40) if player.global_position.y < 280.0 else Vector2(0, -40)
	pickup.position = player.global_position + offset
	get_tree().current_scene.add_child(pickup)


# --- Dialogue, rooms, endings --------------------------------------------------

func start_dialogue(speaker: String, lines: PackedStringArray, flag_to_set := "") -> void:
	if lines.is_empty():
		message.emit("(This object has no dialogue lines set)")
		return
	dialogue_requested.emit(speaker, lines, flag_to_set)

func go_to_room(room_path: String, spawn_name := "") -> void:
	next_spawn = spawn_name
	get_tree().change_scene_to_file(room_path)

var _finale_started := false

## Last scene: cutscene + timed choice (see finale.gd)
func start_finale() -> void:
	if _finale_started:
		return
	_finale_started = true
	print("finale starting")
	get_tree().root.add_child(load("res://scripts/finale.gd").new())

func finish_game(ending_id: String) -> void:
	if ending != "":
		return
	running = false
	ending = ending_id
	end_hold_progress = 0.0
	get_tree().paused = false
	get_tree().change_scene_to_file(ENDING_SCENE)

func reset_game() -> void:
	_finale_started = false
	cycle = 1
	flags.clear()
	temp_flags.clear()
	inventory.clear()
	inventory_changed.emit()
	pending_item = null
	ending = ""
	next_spawn = ""
	_reset_timer(start_duration())
	running = true
	loop_started.emit(cycle)
	get_tree().change_scene_to_file(START_ROOM)
