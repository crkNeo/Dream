class_name TdCharge
extends Node2D
## 起手時地上亮起來的記號，每一招都是自己那樣東西的樣子。
## 全部壓在攻擊預告下面，用虛線和細線，不會看成預告。不用疊加的畫法，站在路燈下才看得出顏色。

const INK := 2.0

var kind := &""
var tint := Color.WHITE
var pale := Color.WHITE
## 地面座標的方向。
var aim := Vector2.RIGHT
var reach := 30.0
var life := 0.34

var _age := 0.0


func _init() -> void:
	z_index = -2


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var part := _age / life
	var open := 1.0 - pow(1.0 - minf(part * 2.6, 1.0), 3.0)
	var fade := 1.0 - smoothstep(0.5, 1.0, part)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	match kind:
		&"ticket":
			_draw_tickets(open, fade)
		&"bell":
			_draw_rings(open, fade)
		&"stamp":
			_draw_pad(open, fade)
		&"alarm":
			_draw_dial(open, fade)
		&"bus":
			_draw_route(open, fade)
		&"teeth":
			_draw_wires(open, fade)
		&"shadow":
			_draw_fingers(open, fade)
		&"chase":
			_draw_steps(open, fade)
		&"whisper":
			_draw_hearts(open, fade)
		&"brand":
			_draw_brand(open, fade)
		&"weak":
			_draw_weak(minf(_age * 4.0, 1.0), 1.0 - smoothstep(0.9, 1.0, part))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## 當票：三張有齒孔的紙，在腳邊攤開成扇形。
func _draw_tickets(open: float, fade: float) -> void:
	for index: int in 3:
		var way := aim.rotated((index - 1) * 0.55 * open)
		var side := way.orthogonal() * 8.0
		var near := way * lerpf(4.0, 14.0, open)
		var far := near + way * 20.0
		draw_polyline(
			PackedVector2Array([near + side, far + side, far - side, near - side, near + side]),
			Color(tint, 0.8 * fade), INK
		)
		var tear := near + way * 6.0
		draw_dashed_line(tear + side, tear - side, Color(pale, 0.9 * fade), INK, 2.0)


## 鈴：由外往內收的三圈，每圈缺一角。
func _draw_rings(open: float, fade: float) -> void:
	for index: int in 3:
		var wide := lerpf(44.0, 10.0 + index * 9.0, open)
		var from := index * 2.1 + open * 3.0
		draw_arc(Vector2.ZERO, wide, from, from + TAU * 0.78, 30, Color(tint, 0.75 * fade), INK)


## 印章：四個角往中間夾，像對準要蓋的地方。
func _draw_pad(open: float, fade: float) -> void:
	var wide := lerpf(34.0, 18.0, open)
	for turn: int in 4:
		var way := Vector2.ONE.rotated(turn * PI * 0.5)
		var corner := way * wide
		var tip := Vector2(corner.x - signf(corner.x) * 10.0, corner.y)
		var top := Vector2(corner.x, corner.y - signf(corner.y) * 10.0)
		draw_polyline(PackedVector2Array([tip, corner, top]), Color(pale, 0.9 * fade), 2.0)
	draw_arc(Vector2.ZERO, wide * 0.8, 0.0, TAU, 28, Color(tint, 0.6 * fade), INK)


## 鬧鐘：十二個刻度，兩根針轉到十二點。
func _draw_dial(open: float, fade: float) -> void:
	for index: int in 12:
		var way := Vector2.from_angle(TAU * index / 12.0)
		var inner := 24.0 if index % 3 == 0 else 28.0
		if index / 12.0 <= open:
			draw_line(way * inner, way * 33.0, Color(pale, 0.9 * fade), INK)
	draw_arc(Vector2.ZERO, 36.0, 0.0, TAU * open, 36, Color(tint, 0.7 * fade), INK)
	var late := 1.0 - open
	var long_hand := Vector2.from_angle(-2.356 + late * 9.0) * 21.0
	var short_hand := Vector2.from_angle(-2.356 + late * 3.0) * 13.0
	draw_line(Vector2.ZERO, long_hand, Color(pale, fade), 2.0)
	draw_line(Vector2.ZERO, short_hand, Color(tint, fade), 2.0)


## 公車：一條路線圖，一站一站亮過去。
func _draw_route(open: float, fade: float) -> void:
	var far := reach * open
	draw_dashed_line(aim * 14.0, aim * maxf(far, 15.0), Color(tint, 0.65 * fade), 2.0, 7.0)
	for stop: int in 6:
		var at := reach * (stop + 0.5) / 6.0
		if at < far:
			draw_arc(aim * at, 5.0, 0.0, TAU, 14, Color(pale, 0.9 * fade), INK)


## 燈泡：鎢絲一節一節往前爬，忽明忽暗。
func _draw_wires(open: float, fade: float) -> void:
	for index: int in 5:
		var way := aim.rotated((index - 2) * 0.22)
		var line := PackedVector2Array()
		for step: int in 9:
			var side := way.orthogonal() * (3.5 if step % 2 == 0 else -3.5)
			line.append(way * (10.0 + step * 9.0 * open) + side)
		var blink := 0.5 + 0.5 * sin(_age * 90.0 + index * 2.0) if Feel.flash_enabled else 0.6
		draw_polyline(line, Color(pale if index == 2 else tint, (0.4 + 0.5 * blink) * fade), 1.0)


## 黑影：六根手指從外面摸進來。
func _draw_fingers(open: float, fade: float) -> void:
	for index: int in 6:
		var turn := TAU * index / 6.0 + 0.3
		var line := PackedVector2Array()
		for step: int in 7:
			var gap := lerpf(46.0, 46.0 - step * 6.0, open)
			line.append(Vector2.from_angle(turn + step * 0.16 * open) * gap)
		draw_polyline(line, Color(tint, 0.8 * fade), 3.0)
		draw_circle(line[-1], 3.0, Color(pale, 0.8 * fade))


## 追擊：腳下一圈，八道往外射的速度線。
func _draw_steps(open: float, fade: float) -> void:
	for index: int in 8:
		var way := Vector2.from_angle(TAU * index / 8.0 + 0.2)
		var near := way * lerpf(8.0, 26.0, open)
		draw_line(near, way * lerpf(12.0, 46.0, open), Color(pale, 0.8 * fade), 2.0)
	draw_arc(Vector2.ZERO, lerpf(6.0, 24.0, open), 0.0, TAU, 28, Color(tint, 0.8 * fade), 2.0)


## 悄悄話：一圈小愛心，往外轉開。
func _draw_hearts(open: float, fade: float) -> void:
	for index: int in 7:
		var at := Vector2.from_angle(TAU * index / 7.0 + open * 1.4) * lerpf(8.0, 34.0, open)
		var shape := PackedVector2Array()
		for point: Vector2 in [
			Vector2(0, 5), Vector2(-5, -1), Vector2(-3, -5), Vector2(0, -2), Vector2(3, -5), Vector2(5, -1)
		]:
			# 轉四十五度，尖端才會朝畫面下方。
			shape.append(at + point.rotated(-PI * 0.25))
		draw_colored_polygon(shape, Color(pale if index % 2 == 0 else tint, 0.85 * fade))


## 烙印過的招：一圈縫線，外面八個火苗。
func _draw_brand(open: float, fade: float) -> void:
	for index: int in 16:
		var from := TAU * index / 16.0
		draw_arc(Vector2.ZERO, 30.0 * open, from, from + TAU / 28.0, 4, Color(tint, fade), 2.0)
	for index: int in 8:
		var way := Vector2.from_angle(TAU * index / 8.0)
		var side := way.orthogonal() * 3.0
		var root := way * 33.0 * open
		var tip := root + way * (8.0 + 4.0 * sin(_age * 40.0 + index * 1.7))
		draw_colored_polygon(PackedVector2Array([root + side, tip, root - side]), Color(pale, 0.9 * fade))


## 王露出破綻：金色虛線圈慢慢轉，外圈是剩下的時間。
func _draw_weak(open: float, fade: float) -> void:
	for index: int in 14:
		var from := TAU * index / 14.0 + _age * 0.8
		draw_arc(Vector2.ZERO, reach * open, from, from + TAU / 26.0, 5, Color(tint, 0.7 * fade), 2.0)
	var left := 1.0 - _age / life
	draw_arc(Vector2.ZERO, reach * 1.14 * open, 0.0, TAU * left, 48, Color(pale, 0.8 * fade), INK)
