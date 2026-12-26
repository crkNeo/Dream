class_name TdStain
extends Node2D
## 招式過後留在地上的痕跡，在攻擊預告下面，慢慢淡掉。

enum Kind { INK, BURN, WARM, STREAK }

const SHADER := preload("res://shaders/dream_stain.gdshader")

var reach := 48.0
var life := 2.0
var look := ShaderMaterial.new()

var _age := 0.0


static func create(kind: Kind, wide: float, seconds: float, body: Color, ember: Color) -> TdStain:
	var stain := TdStain.new()
	stain.reach = wide
	stain.life = seconds
	stain.look.shader = SHADER
	stain.look.set_shader_parameter("noise_tex", TdEffects.NOISE)
	stain.look.set_shader_parameter("kind", kind)
	stain.look.set_shader_parameter("reach", wide)
	stain.look.set_shader_parameter("body", body)
	stain.look.set_shader_parameter("ember", ember)
	stain.look.set_shader_parameter("phase", randf())
	return stain


func _init() -> void:
	z_index = -3
	material = look


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= life:
		queue_free()
		return
	look.set_shader_parameter("progress", _age / life)


func _draw() -> void:
	var half := Vector2(reach * 1.5, reach * 0.76)
	draw_rect(Rect2(-half, half * 2.0), Color.WHITE)
