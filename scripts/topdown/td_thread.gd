class_name TdThread
extends Node2D
## 恐慌從死掉的敵人竄到旁邊的敵人，一條會扭的黑線。

const LIFE := 0.5

var from := Vector2.ZERO
var to := Vector2.ZERO
var tint := Color(0.78, 0.48, 1.0)

var _age := 0.0
var _seed := randf() * 60.0


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var start := TdMap.to_screen(from) - position + Vector2(0, -16)
	var end := TdMap.to_screen(to) - position + Vector2(0, -18)
	var side := (end - start).orthogonal().normalized()
	var head := clampf(_age / LIFE * 2.2, 0.0, 1.0)
	var tail := clampf(_age / LIFE * 2.2 - 1.2, 0.0, 1.0)
	var steps := maxi(int(start.distance_to(end) / 1.5), 2)
	var dots: Array[Vector3] = []
	for index: int in steps:
		var part := float(index) / steps
		if part < tail or part > head:
			continue
		var bend := sin(part * PI)
		var sway := sin(part * 11.0 + _seed + _age * 30.0) * 5.0 + sin(part * 27.0 + _seed) * 2.0
		var at := (start.lerp(end, part) + side * sway * bend - Vector2(0, bend * 14.0)).round()
		var width := 5.0 if part > head - 0.3 else 3.0
		dots.append(Vector3(at.x, at.y, width))
	# 先畫完整條黑邊再畫亮芯，線才不會斷成一點一點。
	for dot: Vector3 in dots:
		var corner := Vector2(dot.x - 1.0, dot.y - 1.0)
		draw_rect(Rect2(corner, Vector2.ONE * (dot.z + 1.0)), Color(0.05, 0.02, 0.1, 0.9))
	for dot: Vector3 in dots:
		draw_rect(Rect2(dot.x, dot.y, dot.z - 1.0, dot.z - 1.0), tint)
