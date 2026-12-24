class_name TdPillar
extends Node2D
## 從地上往上衝的黑影柱。

const SHADER := preload("res://shaders/dream_pillar.gdshader")

var wide := 30.0
var tall := 90.0
var full := 0.5

var _age := 0.0
var _ink := ShaderMaterial.new()


func _init() -> void:
	_ink.shader = SHADER
	_ink.set_shader_parameter("noise_tex", TdEffects.NOISE)
	_ink.set_shader_parameter("phase", randf())
	material = _ink


func paint(core: Color, vein: Color, rim: Color, tip: Color) -> void:
	for pair: Array in [[&"core", core], [&"vein", vein], [&"rim", rim], [&"tip", tip]]:
		var color: Color = pair[1]
		_ink.set_shader_parameter(pair[0], Vector3(color.r, color.g, color.b))


func _ready() -> void:
	_ink.set_shader_parameter("wide", wide)
	_ink.set_shader_parameter("tall", tall)
	_ink.set_shader_parameter("progress", 0.0)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	_ink.set_shader_parameter("progress", minf(_age / full, 1.0))
	if _age >= full:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-wide, -tall * 1.3, wide * 2.0, tall * 1.3 + wide * 0.4), Color.WHITE)
