extends CanvasLayer
## Autoload: Chaos

const SHADER_CODE := """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float burst = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float k = intensity;
	uv.x += sin(uv.y * 30.0 + TIME * 2.5) * 0.002 * k;
	float glitch = burst;
	float kk = max(k, 0.5);
	uv.x += glitch * 0.012 * kk * sin(uv.y * 4.0 + TIME * 12.0);
	uv.y += glitch * 0.003 * kk * sin(uv.x * 10.0);
	float ca = 0.002 * k + glitch * 0.004 * kk;
	float r = texture(screen_tex, uv + vec2(ca, 0.0)).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - vec2(ca, 0.0)).b;
	vec3 col = vec3(r, g, b);
	float vig = smoothstep(0.9, 0.3, distance(SCREEN_UV, vec2(0.5)));
	col *= mix(1.0, vig, 0.6 * k);
	COLOR = vec4(col, 1.0);
}
"""

signal glitch

var _rect: ColorRect
var _next := 3.0
var _burst := 0.0
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shader := Shader.new()
	shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.size = Vector2(640, 352)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


func _shake_camera(k: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var cam := player.get_node_or_null("Camera2D") as Camera2D if player else null
	if cam == null:
		return
	var amount := 0.0
	if GameState.running and not get_tree().paused:
		amount = k * k * 1.2 + (k * 2.0 if _burst > 0.0 else 0.0)   # stronger during a glitch
	cam.offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))


func _process(delta: float) -> void:
	_rect.visible = GameState.running
	var k: float = GameState.chaos()
	_mat.set_shader_parameter("intensity", k)
	_shake_camera(k)
	if not GameState.running:
		return
	# Random glitch bursts: more often as chaos grows
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(1.5, 4.0) / (0.4 + k)
		_burst = 0.3
		glitch.emit()
	_burst = maxf(_burst - delta, 0.0)
	# smooth rise and fall instead of an on/off cut
	var b := sin(PI * (1.0 - _burst / 0.3)) if _burst > 0.0 else 0.0
	_mat.set_shader_parameter("burst", b)
