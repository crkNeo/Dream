class_name TdWarning
extends Node2D
## 敵人的攻擊範圍預告。貼在地上，永遠畫在角色下面。王的招式（TdHazard）也用這裡的畫法。

const EDGE := Color(1.0, 0.45, 0.35, 0.8)
## 倒戈的敵人不會打到主角，換成淡淡的粉紫色。
const SAFE_EDGE := Color(1.0, 0.6, 0.9, 0.4)

static var _shared: ShaderMaterial


func _ready() -> void:
	z_index = -1
	material = paint()


func _draw() -> void:
	var host := get_parent() as TdEnemy
	if host == null or not host.is_warning():
		return
	var part := host.warning_progress()
	if host.charge_speed > 0.0:
		host.draw_lane(self, host.lane_length, host.radius + 3.0, part)
	else:
		host.draw_sector(self, host.strike_reach, host.strike_half_angle, part)


## 所有預告共用同一份材質，填到哪裡寫在頂點顏色裡。
static func paint() -> ShaderMaterial:
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = preload("res://shaders/dream_warning.gdshader")
		_shared.set_shader_parameter("noise_tex", TdEffects.NOISE)
	return _shared


static func edge_of(is_safe: bool) -> Color:
	return SAFE_EDGE if is_safe else EDGE


## 扇形。half_angle 到 PI 就是整圈。座標是地面座標，呼叫的人要先套 GROUND_BASIS。
static func fan(
	on: CanvasItem, reach: float, half_angle: float, aim: Vector2, part: float, is_safe := false
) -> void:
	if reach <= 1.0:
		return
	var is_round := half_angle >= PI
	var steps := 40 if is_round else 24
	var rim := PackedVector2Array()
	var sides := PackedFloat32Array()
	for index: int in steps + 1:
		var turn := lerpf(-1.0, 1.0, float(index) / steps)
		rim.append(aim.rotated(turn * minf(half_angle, PI)) * reach)
		sides.append(0.0 if is_round else absf(turn))
	_wedges(on, rim, sides, Color(part, float(is_safe), 0.0))
	if not is_round:
		rim.insert(0, Vector2.ZERO)
		rim.append(Vector2.ZERO)
	on.draw_polyline(rim, edge_of(is_safe), 1.5)


## 任意形狀的一圈：從中心往外一片一片畫。整塊丟給引擎切三角形的話，邊太細長時會失敗。
static func ring(
	on: CanvasItem, outline: PackedVector2Array, part: float, is_safe := false
) -> void:
	var rim := outline.duplicate()
	rim.append(rim[0])
	var sides := PackedFloat32Array()
	sides.resize(rim.size())
	_wedges(on, rim, sides, Color(part, float(is_safe), 0.0))
	on.draw_polyline(rim, edge_of(is_safe), 1.5)


static func _wedges(
	on: CanvasItem, rim: PackedVector2Array, sides: PackedFloat32Array, info: Color
) -> void:
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for index: int in rim.size() - 1:
		points.append_array([Vector2.ZERO, rim[index], rim[index + 1]])
		var middle := (sides[index] + sides[index + 1]) * 0.5
		spots.append_array([
			Vector2(1.0, 1.0 + middle), Vector2(2.0, 1.0 + sides[index]),
			Vector2(2.0, 1.0 + sides[index + 1]),
		])
	_triangles(on, points, spots, info)


## 一條直線範圍。從中線切成兩半，兩邊才都有亮邊。
static func lane(
	on: CanvasItem, length: float, half: float, aim: Vector2, part: float, is_safe := false
) -> void:
	if length <= 1.0:
		return
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	var end := aim * length
	var border := PackedVector2Array()
	for turn: float in [1.0, -1.0]:
		var side := aim.orthogonal() * half * turn
		points.append_array([Vector2.ZERO, side, side + end, Vector2.ZERO, side + end, end])
		spots.append_array([
			Vector2(1, 1), Vector2(1, 2), Vector2(2, 2), Vector2(1, 1), Vector2(2, 2), Vector2(2, 1),
		])
		border.append_array([side, side + end] if turn > 0.0 else [side + end, side])
	_triangles(on, points, spots, Color(part, float(is_safe), 0.0))
	border.append(border[0])
	on.draw_polyline(border, edge_of(is_safe), 1.5)


## 有洞的一大片，切成一條一條給進來，整片一起變深。
static func strips(on: CanvasItem, boxes: Array[Rect2], part: float) -> void:
	var points := PackedVector2Array()
	var spots := PackedVector2Array()
	for box: Rect2 in boxes:
		var right := Vector2(box.end.x, box.position.y)
		var left := Vector2(box.position.x, box.end.y)
		points.append_array([box.position, right, box.end, box.position, box.end, left])
		for index: int in 6:
			spots.append(Vector2.ONE)
	_triangles(on, points, spots, Color(part, 0.0, 1.0))


static func _triangles(
	on: CanvasItem, points: PackedVector2Array, spots: PackedVector2Array, info: Color
) -> void:
	if points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(
		on.get_canvas_item(), PackedInt32Array(range(points.size())), points,
		PackedColorArray([info]), spots
	)
