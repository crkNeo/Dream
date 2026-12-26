class_name TdFlare
extends Node2D
## 命中那一下的亮光：順著打過去的方向拉長的一顆星，亮一下就收。

const LIFE := 0.15

## 畫面上的方向。
var way := Vector2.RIGHT
var size := 22.0
var tint := Color(1.0, 0.7, 0.3)
## 重擊和爆擊：多兩道斜光和一圈。
var is_big := false

var _age := 0.0
var _tilt := randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)


func _init() -> void:
	z_index = 1


func _ready() -> void:
	material = TdEffects.additive()


func _process(delta: float) -> void:
	# 命中停頓時要停在最亮的樣子。
	if Feel.is_frozen() and _age > 0.03:
		return
	_age += delta
	if _age >= LIFE * (1.5 if is_big else 1.0):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / (LIFE * (1.5 if is_big else 1.0))
	var open := 1.0 - pow(1.0 - minf(part * 3.5, 1.0), 2.0)
	var thin := pow(1.0 - part, 1.3) * (1.0 if Feel.flash_enabled else 0.6)
	_spike(way, size * open, size * 0.13 * thin)
	_spike(way.orthogonal(), size * 0.5 * open, size * 0.1 * thin)
	if not is_big:
		return
	for side: float in [1.0, -1.0]:
		_spike(way.rotated(_tilt * side), size * 0.7 * open, size * 0.07 * thin)
	draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(0.0, 0.7), Vector2.ZERO))
	draw_arc(Vector2.ZERO, size * (0.35 + 0.75 * part), 0.0, TAU, 28, Color(tint, 0.55 * thin), 2.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 一根兩頭尖的光刺，外面有顏色，裡面是白的。
func _spike(toward: Vector2, far: float, thick: float) -> void:
	if far < 1.0 or thick < 0.4:
		return
	for part: Array in [[1.0, Color(tint, 0.6)], [0.5, Color(tint.lightened(0.6), 0.9)]]:
		var long := toward * far * float(part[0])
		var side := toward.orthogonal() * thick * float(part[0])
		draw_colored_polygon(PackedVector2Array([long, side, -long, -side]), part[1] as Color)
