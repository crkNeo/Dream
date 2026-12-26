class_name TdAura
extends Node2D
## 特別的東西身邊的光：腳下一圈裂紋、往上的光柱、背後的光暈、繞著飄的碎片和往上的光點。
## 掛在誰身上就跟著誰。顏色和強弱可以隨時改。

const GROUND := preload("res://shaders/dream_aura.gdshader")
const BEAM := preload("res://shaders/dream_beam.gdshader")
const MOTES := 16
const BITS := 6

var tint := Color.WHITE
## 0 到 1，慢慢靠近 wanted，才不會突然亮起或熄掉。
var power := 0.0
var wanted := 1.0
var reach := 58.0
var tall := 150.0
## 繞著飄的碎片有多大，零代表沒有。
var bit_size := 5.0
var smoke := false

var _clock := randf() * 10.0
var _ring := Layer.new()
var _beam := Layer.new()
var _halo := DreamGlow.new()


## 只負責畫一塊方形，內容由著色器決定。
class Layer extends Node2D:
	var box := Rect2()
	var wave := ShaderMaterial.new()

	func use(shader: Shader) -> void:
		wave.shader = shader
		wave.set_shader_parameter(&"noise_tex", TdEffects.NOISE)
		wave.set_shader_parameter(&"phase", randf())
		material = wave

	func _draw() -> void:
		draw_texture_rect(TdEffects.NOISE, box, false)


static func create(color: Color, wide: float, high: float) -> TdAura:
	var aura := TdAura.new()
	aura.tint = color
	aura.reach = wide
	aura.tall = high
	return aura


func _ready() -> void:
	z_index = 1
	# 地上那圈和黑影同一層，攻擊預告會蓋在它上面。
	_ring.z_as_relative = false
	_ring.z_index = -2
	_ring.box = Rect2(-reach * 1.45, -reach * 0.75, reach * 2.9, reach * 1.5)
	_ring.use(GROUND)
	_ring.wave.set_shader_parameter(&"reach", reach)
	_beam.z_as_relative = false
	_beam.box = Rect2(-reach * 0.62, -tall, reach * 1.24, tall + 6.0)
	_beam.use(BEAM)
	_halo.material = DreamScenery.glow_material()
	_halo.z_as_relative = false
	_halo.lift = tall * 0.3
	_halo.reach = reach * 1.35
	for part: Node2D in [_ring, _halo, _beam]:
		part.show_behind_parent = true
		add_child(part)
	_show()


## 裂紋多明顯。櫃台底下是乾淨的光圈。
func set_cracks(amount: float) -> void:
	_ring.wave.set_shader_parameter(&"cracks", amount)


func _process(delta: float) -> void:
	_clock += delta
	power = move_toward(power, wanted, delta * 1.8)
	_show()


func _show() -> void:
	visible = power > 0.01
	var hue := Vector3(tint.r, tint.g, tint.b)
	for part: Layer in [_ring, _beam]:
		part.wave.set_shader_parameter(&"tint", hue)
		part.wave.set_shader_parameter(&"power", power)
	_halo.color = Color(tint * 0.3 * power, 1.0)
	_halo.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var bright := tint.lerp(Color.WHITE, 0.55)
	# 往上飄的光點，每顆的位置都由編號決定。
	for index: int in MOTES:
		var own := fposmod(index * 0.618, 1.0)
		var age := fposmod(_clock * (0.16 + own * 0.14) + own * 7.0, 1.0)
		var side := sin(own * 40.0) * reach * 0.62 + sin(_clock * 1.3 + own * 20.0) * 5.0
		var at := Vector2(side, -age * tall * 0.72 + cos(own * 31.0) * 12.0).round()
		var fade := sin(age * PI) * power
		draw_rect(Rect2(at, Vector2.ONE * (2.0 if own > 0.6 else 1.0)), Color(bright, fade))
	if smoke:
		_draw_smoke()
	if bit_size <= 0.0:
		return
	for index: int in BITS:
		var turn := _clock * 0.55 + TAU * index / BITS
		var far := reach * (0.72 + 0.1 * sin(index * 2.4))
		var lift := 26.0 + 20.0 * (index % 3) + sin(_clock * 1.6 + index) * 5.0
		var at := Vector2(cos(turn) * far, sin(turn) * far * 0.5 - lift).round()
		# 繞到背後時變小、看不見，才像真的繞過去。
		var near := 0.5 + 0.5 * sin(turn)
		var fade := smoothstep(0.12, 0.4, near) * power
		_draw_bit(at, bit_size * (0.65 + 0.35 * near), index, fade)


## 一小塊碎晶：左右兩面一亮一暗，會慢慢轉。
func _draw_bit(at: Vector2, size: float, index: int, fade: float) -> void:
	var lean := sin(_clock * 0.9 + index * 1.7) * 0.5
	var top := at + Vector2(lean * size, -size * 1.5)
	var low := at + Vector2(-lean * size, size * 1.3)
	var left := at + Vector2(-size * 0.62, 0)
	var right := at + Vector2(size * 0.62, 0)
	var dark := Color(tint.darkened(0.35), fade)
	var pale := Color(tint.lerp(Color.WHITE, 0.6), fade)
	draw_colored_polygon(PackedVector2Array([top, left, low]), dark)
	draw_colored_polygon(PackedVector2Array([top, right, low]), pale)
	draw_line(top, low, Color(1, 1, 1, fade), 1.0)


func _draw_smoke() -> void:
	for index: int in 7:
		var own := fposmod(index * 0.37, 1.0)
		var age := fposmod(_clock * 0.28 + own, 1.0)
		var at := Vector2(sin(own * 50.0 + _clock * 0.7) * (8.0 + 16.0 * age), -30.0 - age * 58.0)
		draw_circle(at.round(), 4.0 + age * 9.0, Color(0.13, 0.1, 0.13, 0.32 * sin(age * PI) * power))
