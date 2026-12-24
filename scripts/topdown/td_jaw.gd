class_name TdJaw
extends Node2D
## 巨大的嘴裡的一顆牙。先張開，再用力咬合，最後碎掉。

const SHEET := preload("res://art/skills/jaw.png")
const CELL := Vector2(28, 44)
const FOOT := 4.0
const OPEN := 0.08
const SNAP := 0.05
const LIFE := 0.36

## 上排的牙從天上往下咬。
var is_upper := false
var column := 0
var size := 1.0

var _age := 0.0


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var rise := clampf(_age / OPEN, 0.0, 1.0)
	var bite := clampf((_age - OPEN) / SNAP, 0.0, 1.0)
	bite *= bite
	var gone := clampf((_age - OPEN - SNAP - 0.07) / (LIFE - OPEN - SNAP - 0.07), 0.0, 1.0)
	var tint := Color(1.0, 1.0, 1.0, 1.0 - gone * gone)
	# 剛咬合的瞬間整排發白。
	if bite >= 1.0 and gone < 0.2:
		tint = Color(1.18, 1.1, 1.25)
	var tall := CELL.y - FOOT
	var source := Rect2(column * CELL.x, 0, CELL.x, tall)
	var center := Vector2(0, -26.0)
	if is_upper:
		center.y = lerpf(-84.0, -46.0, bite) - gone * 10.0
	else:
		center.y = lerpf(-tall * 0.5 * rise, -tall * 0.5 - 4.0, bite) + gone * 10.0
	var scale_by := Vector2(size, size * (0.4 + 0.6 * rise))
	if is_upper:
		scale_by.y *= -1.0
	draw_set_transform(center.round(), 0.0, scale_by)
	var box := Rect2(-CELL.x * 0.5, -tall * 0.5, CELL.x, tall)
	draw_texture_rect_region(SHEET, box, source, tint)
