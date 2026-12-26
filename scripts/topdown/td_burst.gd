class_name TdBurst
extends Node2D
## 貼地的衝擊波，播完自己消失。

## 光刺、聲音、液體、塵、碎玻璃。順序和 dream_burst.gdshader 一致。
enum Style { SPIKE, SOUND, SPLASH, DUST, SHARD }

const SHADER := preload("res://shaders/dream_burst.gdshader")

var reach := 96.0
var full := 0.4
var strength := 1.0
var wave := ShaderMaterial.new()

var _age := 0.0


func _init() -> void:
	# 和黑影同一層，不會蓋住敵人的攻擊預告。
	z_index = -2
	wave.shader = SHADER
	wave.set_shader_parameter("noise_tex", TdEffects.NOISE)
	wave.set_shader_parameter("phase", randf())
	material = wave


## 再變淡一些，和之前的一起算，才不會蓋掉「減少閃光」的設定。
func dim(part: float) -> void:
	strength *= part
	wave.set_shader_parameter("strength", strength)


func paint(deep: Color, mid: Color, hot: Color) -> TdBurst:
	wave.set_shader_parameter("deep", Vector3(deep.r, deep.g, deep.b))
	wave.set_shader_parameter("mid", Vector3(mid.r, mid.g, mid.b))
	wave.set_shader_parameter("hot", Vector3(hot.r, hot.g, hot.b))
	return self


## 用一組顏色上色，依序是亮、中、暗。
func wear(colors: Array[Color]) -> TdBurst:
	return paint(colors[2], colors[1], colors[0])


## 炸開的樣子。ticks 是圈上要幾個刻度，鐘面用。
func shape(style: Style, ticks := 0) -> TdBurst:
	wave.set_shader_parameter("style", style)
	wave.set_shader_parameter("ticks", float(ticks))
	return self


## 改成往中間吸。
func pull_in() -> TdBurst:
	wave.set_shader_parameter("flow", -1.0)
	return self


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
