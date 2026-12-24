class_name TdRibbon
extends Node2D
## 悄悄話傳過去的那條絲帶。會翻面，一面亮一面暗，最後從尾巴開始散掉。

const LIFE := 0.55
const LIGHT := Color(1.0, 0.56, 0.78)
const DARK := Color(0.72, 0.1, 0.42)
const EDGE := Color(0.28, 0.02, 0.2)

## 兩端都是相對自己的畫面座標。
var from := Vector2.ZERO
var to := Vector2.ZERO

var _age := 0.0
var _seed := randf() * 20.0


func _init() -> void:
	z_index = 1


func _process(delta: float) -> void:
	if Feel.is_frozen() and _age > 0.06:
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var side := (to - from).orthogonal().normalized()
	var head := clampf(_age / 0.09, 0.0, 1.0)
	var tail := smoothstep(0.35, 1.0, _age / LIFE)
	var steps := maxi(int(from.distance_to(to) / 1.4), 6)
	var dots: Array[Vector3] = []
	var tints: Array[Color] = []
	for index: int in steps + 1:
		var part := float(index) / steps
		if part > head or part < tail:
			continue
		var bend := sin(part * PI)
		var wave := sin(part * 9.0 + _seed - _age * 7.0) * 9.0 * bend
		var at := from.lerp(to, part) + side * wave - Vector2(0, bend * 22.0)
		var fold := cos(part * 13.0 + _seed + _age * 5.0)
		dots.append(Vector3(at.x, at.y, 2.0 + absf(fold) * 5.0))
		tints.append(LIGHT.lerp(Color.WHITE, 0.4 * fold) if fold > 0.0 else DARK)
	for dot: Vector3 in dots:
		_dab(dot, dot.z + 2.0, EDGE)
	for index: int in dots.size():
		_dab(dots[index], dots[index].z, tints[index])


func _dab(dot: Vector3, size: float, color: Color) -> void:
	var box := Rect2(Vector2(dot.x, dot.y) - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	draw_rect(Rect2(box.position.round(), box.size.round()), color)
