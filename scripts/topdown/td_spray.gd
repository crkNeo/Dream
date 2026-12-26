class_name TdSpray
extends Node2D
## 一把噴出去的碎片。飛行由著色器算，這裡只推時間，所以一把幾十片也不花力氣。
## 飛的時候蓋在角色前面，掉到地上之後壓到攻擊預告下面。播完自己消失。

enum Kind { SPARK, PAPER, GLASS, DROP, PETAL, SMOKE, STAR, CHUNK }

const SHADER := preload("res://shaders/dream_spray.gdshader")
## 一把最多幾片。
const MOST := 96
## 飛得再遠都算在畫面裡，不然起點一離開畫面，整把就不見了。
const AREA := Rect2(-520, -420, 1040, 840)

## 每種碎片平常怎麼飛。沒寫的用著色器的預設值。
const HABITS: Dictionary[Kind, Dictionary] = {
	Kind.SPARK: {
		life = Vector2(0.16, 0.5), size = Vector2(1.0, 2.0), drag = 4.0, fall = 260.0,
		bounce = 0.35, glow = 1.0,
	},
	Kind.PAPER: {
		life = Vector2(1.3, 2.6), size = Vector2(3.0, 6.0), drag = 3.6, fall = 95.0,
		sway = 7.0, glow = 0.0,
	},
	Kind.GLASS: {
		life = Vector2(0.9, 2.2), size = Vector2(2.5, 5.5), drag = 2.6, fall = 420.0,
		bounce = 0.4, glow = 0.35,
	},
	Kind.DROP: {
		life = Vector2(0.9, 2.2), size = Vector2(2.0, 5.0), drag = 2.0, fall = 460.0, glow = 0.0,
	},
	Kind.PETAL: {
		life = Vector2(1.2, 2.6), size = Vector2(3.0, 6.0), drag = 3.2, fall = 70.0,
		sway = 9.0, glow = 0.15,
	},
	Kind.SMOKE: {
		life = Vector2(0.35, 0.9), size = Vector2(9.0, 20.0), drag = 4.2, fall = 0.0, glow = 0.0,
	},
	Kind.STAR: {
		life = Vector2(0.4, 1.1), size = Vector2(5.0, 9.0), drag = 3.4, fall = -14.0, glow = 1.0,
	},
	Kind.CHUNK: {
		life = Vector2(0.9, 2.0), size = Vector2(3.0, 7.0), drag = 1.8, fall = 480.0,
		bounce = 0.32, glow = 0.0,
	},
}

## 全部共用同樣兩份形狀：一份給在飛的，一份給落地的。
static var _air: ArrayMesh
static var _ground: ArrayMesh

var full := 1.0
var look := ShaderMaterial.new()

var _age := 0.0
var _floor := Node2D.new()


static func create(kind: Kind, amount: int, colors: Array[Color], more := {}) -> TdSpray:
	var spray := TdSpray.new()
	var habit := HABITS[kind].merged(more, true)
	var look := spray.look
	look.shader = SHADER
	look.set_shader_parameter("kind", kind)
	look.set_shader_parameter("amount", float(mini(amount, MOST)))
	look.set_shader_parameter("seed", randf() * 90.0)
	for index: int in 3:
		look.set_shader_parameter([&"pale", &"tint", &"deep"][index], colors[index])
	for title: String in habit:
		look.set_shader_parameter(title, habit[title])
	spray.full = (habit.life as Vector2).y + float(habit.get("stagger", 0.0))
	return spray


func _init() -> void:
	z_index = 1
	material = look
	_floor.z_index = -4
	_floor.use_parent_material = true
	add_child(_floor)


func _ready() -> void:
	if _air == null:
		_air = _shape(0.0)
		_ground = _shape(1.0)
	for item: Node2D in [self, _floor]:
		RenderingServer.canvas_item_set_custom_rect(item.get_canvas_item(), true, AREA)
	_floor.draw.connect(func() -> void: _floor.draw_mesh(_ground, null))
	# 命中停頓時就要看得到碎片往外飛。
	_age = 0.02
	look.set_shader_parameter("age", _age)


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= full:
		queue_free()
		return
	look.set_shader_parameter("age", _age)


func _draw() -> void:
	draw_mesh(_air, null)


## 一格一格的小方塊，第幾片寫在 UV 裡，位置交給著色器。
static func _shape(layer: float) -> ArrayMesh:
	var points := PackedVector2Array()
	var marks := PackedVector2Array()
	var picked := PackedInt32Array()
	for index: int in MOST:
		var first := points.size()
		for corner: Vector2 in [
			Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)
		]:
			points.append(corner)
			marks.append(Vector2(index, layer))
		picked.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_INDEX] = picked
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
