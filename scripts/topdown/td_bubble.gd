class_name TdBubble
extends Node2D
## 罩在敵人身上的護盾：一顆肥皂泡，越薄越透明，快破時會裂。

const DOT := preload("res://data/ui_halo.tres")

static var _shared: ShaderMaterial

var _clock := randf() * 5.0
var _seed := randf()
var _pop := 0.0


func _init() -> void:
	z_index = 1
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = preload("res://shaders/dream_bubble.gdshader")
		_shared.set_shader_parameter("noise_tex", TdEffects.NOISE)
	material = _shared


func _process(delta: float) -> void:
	_clock += delta
	var host := get_parent() as TdEnemy
	var is_on := host != null and host.shield > 0.0 and host.is_alive()
	_pop = move_toward(_pop, 1.0 if is_on else 0.0, delta * 7.0)
	visible = _pop > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var host := get_parent() as TdEnemy
	var left := clampf(host.shield / maxf(host.shield_full, 1.0), 0.0, 1.0)
	var size := Vector2(host.radius * 2.1 + 6.0, host.tall * 0.62 + 6.0)
	# 軟軟的：寬的時候矮，高的時候窄。
	var sway := 0.025 * sin(_clock * 4.0)
	size *= (0.7 + 0.3 * _pop) * Vector2(1.0 + sway, 1.0 - sway)
	var box := Rect2(Vector2(0, -host.tall * 0.46) - size, size * 2.0)
	draw_texture_rect(DOT, box, false, Color(left, _pop, _seed))
