class_name TdLips
extends Node2D
## 飄在空中說悄悄話的嘴唇。大的在主角面前，小的貼在敵人耳邊。

const SMALL := preload("res://art/skills/lips.png")
const BIG := preload("res://art/skills/lips_big.png")
const FRAMES := 8

var is_big := false
var life := 0.5
## 離地多高。
var lift := 40.0

var _age := 0.0


func _init() -> void:
	z_index = 1


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var sheet := BIG if is_big else SMALL
	var cell := Vector2(sheet.get_width() / float(FRAMES), sheet.get_height())
	var open := clampf(_age / 0.08, 0.0, 1.0)
	var pop := open + sin(open * PI) * 0.35
	# 說完就變淡，後面的敵人和預告才看得到。
	var fade := clampf((life - _age) / 0.16, 0.0, 1.0) * lerpf(1.0, 0.45, smoothstep(0.2, 0.32, _age))
	var frame := posmod(int(_age * 22.0) + 3, FRAMES)
	var up := lift + _age * 10.0 + (1.0 - fade) * 8.0
	draw_set_transform(Vector2(0, -up).round(), 0.0, Vector2.ONE * maxf(pop, 0.05))
	var source := Rect2(frame * cell.x, 0, cell.x, cell.y)
	draw_texture_rect_region(sheet, Rect2(-cell * 0.5, cell), source, Color(1, 1, 1, fade))
