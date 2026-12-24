class_name TdHand
extends Node2D
## 從黑影裡伸出來的手。升起、抓、縮回去。

const SHEET := preload("res://art/skills/hand.png")
const CELL := Vector2(48, 64)
const FRAMES := 10
## 圖裡手腕底部離圖底幾像素。
const FOOT := 7.0

## 伸出來之前先等幾秒，一群手才不會同時冒出來。
var delay := 0.0
var life := 1.0
## 最多露出多少，1 是整隻。
var height := 1.0
var pace := 9.0
var flipped := false

var _age := 0.0
var _phase := randf() * FRAMES


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= delay + life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var now := _age - delay
	if now <= 0.0:
		return
	var rise := clampf(now / 0.16, 0.0, 1.0)
	# 衝過頭一點再落回來，才有力道。
	var shown := rise + sin(rise * PI) * 0.18
	shown = minf(shown, clampf((life - now) / 0.2, 0.0, 1.0)) * height
	var tall := (CELL.y - FOOT) * minf(shown, 1.0)
	if tall < 2.0:
		return
	var jump := (CELL.y - FOOT) * maxf(shown - 1.0, 0.0)
	var frame := posmod(int(_phase + now * pace), FRAMES)
	var source := Rect2(frame * CELL.x, 0, CELL.x, roundf(tall))
	var target := Rect2(-CELL.x * 0.5, -roundf(tall + jump), CELL.x, roundf(tall))
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 6.0, Color(0.02, 0.0, 0.05, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flipped else 1.0, 1.0))
	draw_texture_rect_region(SHEET, target, source)
