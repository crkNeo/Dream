class_name TdBurst
extends Node2D
## 貼地的衝擊波，播完自己消失。

const SHADER := preload("res://shaders/dream_burst.gdshader")

var reach := 96.0
var full := 0.4
var wave := ShaderMaterial.new()

var _age := 0.0


func _init() -> void:
	# 和黑影同一層，不會蓋住敵人的攻擊預告。
	z_index = -2
	wave.shader = SHADER
	wave.set_shader_parameter("noise_tex", TdEffects.NOISE)
	wave.set_shader_parameter("phase", randf())
	material = wave


## 變淡。1 是原本的亮度。
func dim(strength: float) -> void:
	wave.set_shader_parameter("strength", strength)


func paint(deep: Color, mid: Color, hot: Color) -> void:
	wave.set_shader_parameter("deep", Vector3(deep.r, deep.g, deep.b))
	wave.set_shader_parameter("mid", Vector3(mid.r, mid.g, mid.b))
	wave.set_shader_parameter("hot", Vector3(hot.r, hot.g, hot.b))


func _ready() -> void:
	wave.set_shader_parameter("reach", reach)
	# 命中停頓時就要看得到波。
	_age = full * 0.12
	wave.set_shader_parameter("progress", _age / full)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	wave.set_shader_parameter("progress", minf(_age / full, 1.0))
	if _age >= full:
		queue_free()


func _draw() -> void:
	var half := Vector2(reach * 1.55, reach * 0.78)
	draw_rect(Rect2(-half, half * 2.0), Color.WHITE)
