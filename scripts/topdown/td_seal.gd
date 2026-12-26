class_name TdSeal
extends Node2D
## 蓋章留在地上的印子，慢慢淡掉。

const LIFE := 2.4
const INK := Color(0.2, 0.36, 0.95)

static var _shared: ShaderMaterial

var reach := 48.0

var _age := 0.0


func _init() -> void:
	z_index = -3
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = preload("res://shaders/dream_ink.gdshader")
		_shared.set_shader_parameter("noise_tex", TdEffects.NOISE)
	material = _shared


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var tint := Color(INK, 0.85 * (1.0 - smoothstep(0.35, 1.0, _age / LIFE)))
	# 貼在地上，字的上方朝畫面上方。
	draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(0.0, 0.5), Vector2.ZERO))
	var wide := reach * sqrt(2.0)
	draw_arc(Vector2.ZERO, wide * 0.94, 0.0, TAU, 48, tint, 5.0)
	draw_arc(Vector2.ZERO, wide * 0.78, 0.0, TAU, 48, tint, 2.0)
	var size := roundi(wide * 1.05)
	var font := ThemeDB.fallback_font
	var at := Vector2(-size * 0.5, size * 0.37)
	draw_string(font, at, "當", HORIZONTAL_ALIGNMENT_CENTER, size, size, tint)
	draw_set_transform_matrix(Transform2D.IDENTITY)
