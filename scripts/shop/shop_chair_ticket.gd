class_name ShopChairTicket
extends Node2D
## 散客本人不在，椅子上放著他的當票，傳送門就從票旁邊開。

var _clock := 0.0


func _ready() -> void:
	visible = false
	position = ShopActor.to_screen(Shop.SEAT) + Vector2(0, ShopActor.SEATED_AHEAD)


func _process(delta: float) -> void:
	_clock += delta
	if visible:
		queue_redraw()


func _draw() -> void:
	var at := Vector2(4, -20.0 - ShopActor.SEATED_AHEAD)
	var pulse := 0.7 + 0.3 * sin(_clock * 3.0)
	draw_circle(at, 13.0, Color(0.5, 1.0, 0.92, 0.16 * pulse))
	var paper := PackedVector2Array([
		at + Vector2(-9, 0), at + Vector2(0, -5), at + Vector2(9, 0), at + Vector2(0, 5)
	])
	draw_colored_polygon(paper, ShopView.PAPER)
	draw_line(at + Vector2(-4, 0), at + Vector2(1, -2.5), ShopView.INK, 0.8)
	draw_line(at + Vector2(-1, 1.5), at + Vector2(4, -1), ShopView.INK, 0.8)
	draw_circle(at + Vector2(3, 1.5), 1.6, Color(0.75, 0.15, 0.18))
