class_name TdMark
extends Node2D
## 地上的痕跡：鞋印，或踩裂的地面。慢慢淡掉。

var is_crack := false
var heading := Vector2.RIGHT
var is_left := false
var reach := 50.0
var life := 2.6
## 裂縫裡透出來的光。
var glow := Color(1.0, 0.7, 0.35)

var _age := 0.0
var _lines: Array[PackedVector2Array] = []


func _init() -> void:
	z_index = -3


func _ready() -> void:
	if not is_crack:
		return
	for index: int in 9:
		var way := Vector2.from_angle(TAU * index / 9.0 + randf_range(-0.25, 0.25))
		var line := PackedVector2Array([way * 6.0])
		for step: int in range(1, 5):
			var bend := way.rotated(randf_range(-0.4, 0.4))
			line.append(line[-1] + bend * reach * randf_range(0.16, 0.26))
		_lines.append(line)


func _process(delta: float) -> void:
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - smoothstep(0.4, 1.0, _age / life)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	if is_crack:
		draw_circle(Vector2.ZERO, reach * 0.5, Color(0.02, 0.01, 0.04, 0.4 * fade))
		for line: PackedVector2Array in _lines:
			draw_polyline(line, Color(0.02, 0.01, 0.04, 0.85 * fade), 3.0)
			draw_polyline(line, Color(glow, 0.75 * fade * fade), 1.0)
		return
	var side := heading.orthogonal() * (9.0 if is_left else -9.0)
	var ink := Color(0.10, 0.01, 0.05, 0.62 * fade)
	draw_circle(side + heading * 9.0, 7.0, ink)
	draw_circle(side + heading * 3.0, 6.0, ink)
	draw_circle(side - heading * 10.0, 5.5, ink)
