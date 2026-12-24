class_name TdLove
extends Node2D
## 倒戈的敵人頭上那顆會轉的愛心，旁邊有小愛心繞著飛。跟著敵人走。

const SHEET := preload("res://art/skills/heart.png")
const CELL := 32.0
const FRAMES := 8
const MINI: Array[Vector2] = [
	Vector2(-1, -1), Vector2(1, -1), Vector2(-2, 0), Vector2(-1, 0), Vector2(0, 0),
	Vector2(1, 0), Vector2(2, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)
]

var host: TdEnemy

var _age := 0.0


func _init() -> void:
	z_index = 2


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if not host.is_in_love():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var open := clampf(_age / 0.16, 0.0, 1.0)
	var pop := open + sin(open * PI) * 0.7
	# 快回神時一直縮放，提醒時間要到了。
	var left := host.charm_ratio()
	if left < 0.3:
		pop *= 0.8 + 0.2 * sin(_age * 30.0)
	var top := -host.tall - 32.0 + sin(_age * 5.0) * 2.0
	_draw_orbit(top + 14.0, false)
	draw_set_transform(Vector2(0, top).round(), 0.0, Vector2.ONE * pop)
	var frame := posmod(int(_age * 9.0), FRAMES)
	var box := Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL)
	draw_texture_rect_region(SHEET, box, Rect2(frame * CELL, 0, CELL, CELL))
	draw_set_transform(Vector2.ZERO)
	_draw_orbit(top + 14.0, true)


func _draw_orbit(height: float, is_front: bool) -> void:
	for index: int in 5:
		var turn := _age * 4.2 + index * TAU / 5.0
		if (sin(turn) > 0.0) != is_front:
			continue
		var at := Vector2(cos(turn) * 22.0, height + sin(turn) * 7.0).round()
		var tint := Color(1.0, 0.62, 0.8) if is_front else Color(0.72, 0.14, 0.42)
		for dot: Vector2 in MINI:
			draw_rect(Rect2(at + dot, Vector2.ONE), tint)
