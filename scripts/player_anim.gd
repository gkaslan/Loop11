extends AnimatedSprite2D
## Walk animation. Attach to an AnimatedSprite2D named "Anim" under Player.
## Sheet layout: 4 columns (frames) x 4 rows (up, left, down, right)

const DIRS := ["up", "left", "down", "right"]   # same order as the rows in the PNG

@export var sheet: Texture2D
@export var fps := 8.0

var _dir := "down"   # faces the camera at start


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sheet == null:
		push_warning("player_anim.gd: no sheet set")
		set_process(false)
		return

	var cell := Vector2(sheet.get_width() / 4.0, sheet.get_height() / 4.0)
	var frames := SpriteFrames.new()
	for row in 4:
		frames.add_animation(DIRS[row])
		frames.set_animation_speed(DIRS[row], fps)
		for col in 4:
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(Vector2(col, row) * cell, cell)
			frames.add_frame(DIRS[row], tex)
	sprite_frames = frames
	animation = _dir


func _process(_delta: float) -> void:
	var v: Vector2 = get_parent().velocity
	if v.length() < 1.0:
		stop()          # standing still: first frame
		return
	if absf(v.x) > absf(v.y):
		_dir = "right" if v.x > 0.0 else "left"
	else:
		_dir = "down" if v.y > 0.0 else "up"
	play(_dir)


## The part of the sheet currently shown (used by the ghosts)
func region() -> Rect2:
	if sheet == null:
		return Rect2()
	return (sprite_frames.get_frame_texture(animation, frame) as AtlasTexture).region
