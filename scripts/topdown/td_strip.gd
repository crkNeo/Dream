class_name TdStrip
extends Node2D
## 名單甩出去的樣子：一條寫著字的長紙，沿著紅線抽過去再縮回來。

const LIFE := 0.32
const PIECES := 18
const PAPER := Color(0.95, 0.96, 1.0)
const LINE := Color(0.45, 0.55, 0.75)

## 終點，相對自己的畫面座標。
var to := Vector2.ZERO

var _age := 0.0


func _init() -> void:
	z_index = 1


func _process(delta: float) -> void:
	if Feel.is_frozen() and _age > 0.05:
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / LIFE
	var tail := clampf(part * 2.0 - 1.0, 0.0, 1.0)
	var side := to.orthogonal().normalized()
	var points := PackedVector2Array()
	for index: int in PIECES + 1:
		var along := lerpf(tail, minf(0.4 + part * 3.0, 1.0), float(index) / PIECES)
		var wave := sin(along * 15.0 - part * 16.0) * 5.0 * along * (1.0 - part)
		points.append(to * along + side * wave + Vector2(0, -8))
	var half := 4.5 * (1.0 - part * 0.5)
	for index: int in PIECES:
		var one := points[index]
		var other := points[index + 1]
		var edge := side * half
		# 紙面跟著起伏，朝上的亮、翻過去的暗。
		var slope := cos(float(index) / PIECES * 15.0 - part * 16.0)
		var tint := PAPER.darkened(0.22 - 0.22 * slope)
		draw_primitive(
			PackedVector2Array([one - edge, other - edge, other + edge, one + edge]),
			PackedColorArray([tint, tint, tint, tint]), PackedVector2Array()
		)
		# 一行一個名字，長短不一。
		if index % 2 == 1:
			var long := 0.35 + 0.45 * absf(sin(index * 1.9))
			draw_line(one - edge * 0.7, one - edge * 0.7 + edge * 2.0 * long, LINE, 1.0)
