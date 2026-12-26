class_name ShopWindow
extends Node2D
## 窗外對街站著一個人，一晚比一晚近。沒有人提起他。
## 他拿著手機貼在耳朵上，鋪子的電話在響，他的手機就亮著。

## 四格玻璃在畫面上的形狀，人只畫在玻璃裡，不會蓋到窗框。
const PANES: Array[PackedVector2Array] = [
	[Vector2(295, 37), Vector2(315, 47), Vector2(315, 66), Vector2(295, 57)],
	[Vector2(319, 49), Vector2(335, 56), Vector2(335, 76), Vector2(319, 69)],
	[Vector2(295, 60), Vector2(315, 69), Vector2(315, 86), Vector2(295, 77)],
	[Vector2(319, 72), Vector2(335, 79), Vector2(335, 98), Vector2(319, 89)],
]
const AREA := Rect2i(295, 37, 40, 61)
## 第一晚和第十晚：腳在哪、多高。
const FAR := Vector3(327, 92, 14)
const NEAR := Vector3(325, 128, 74)
const BODY := Color(0.05, 0.06, 0.14)
const SCREEN := Color(0.78, 0.93, 1.0)
## 手機貼在耳朵旁邊，單位同 _is_body()。
const PHONE := Vector2(0.1, 0.89)

var shop: Shop

var _drawn_night := -1
var _dark: ImageTexture
var _lit: ImageTexture
var _was_lit := false


func _process(_delta: float) -> void:
	# 第十晚他進門了，窗外就沒有人。
	visible = shop.light() != "dawn" and shop.guest_id != LateLines.BROTHER
	var is_lit := shop.phone.is_ringing()
	if Story.night != _drawn_night or is_lit != _was_lit:
		_was_lit = is_lit
		queue_redraw()


## 現在站在哪：x、y 是腳，z 是多高。
static func stand(night: int) -> Vector3:
	var part := clampf((night - 1) / 9.0, 0.0, 1.0)
	var body := FAR.lerp(NEAR, pow(part, 1.3))
	# 中間幾晚站低一點，頭才不會剛好躲在窗框後面。
	body.y += 5.0 * sin(part * PI)
	return body


static func is_glass(at: Vector2) -> bool:
	return PANES.any(func(pane: PackedVector2Array) -> bool:
		return Geometry2D.is_point_in_polygon(at, pane))


func _draw() -> void:
	if Story.night != _drawn_night:
		_drawn_night = Story.night
		_dark = ImageTexture.create_from_image(_paint(stand(Story.night), false))
		_lit = ImageTexture.create_from_image(_paint(stand(Story.night), true))
	draw_texture(_lit if _was_lit else _dark, Vector2(AREA.position))


## 光也只畫在玻璃裡。
static func _paint(body: Vector3, is_lit: bool) -> Image:
	var image := Image.create_empty(AREA.size.x, AREA.size.y, false, Image.FORMAT_RGBA8)
	for y: int in AREA.size.y:
		for x: int in AREA.size.x:
			var at := Vector2(AREA.position) + Vector2(x + 0.5, y + 0.5)
			if not is_glass(at):
				continue
			var spot := Vector2((at.x - body.x) / body.z, (body.y - at.y) / body.z)
			var is_body := _is_body(spot.x, spot.y)
			var near := maxf(1.0 - spot.distance_to(PHONE) / 0.22, 0.0) if is_lit else 0.0
			if is_lit and absf(spot.x - PHONE.x) < 0.028 and absf(spot.y - PHONE.y) < 0.055:
				image.set_pixel(x, y, SCREEN)
			elif is_body:
				image.set_pixel(x, y, BODY.lerp(SCREEN, near * near * 0.6))
			elif near > 0.0:
				image.set_pixel(x, y, Color(SCREEN, near * 0.25))
	return image


## 人形。across 是離中線多遠，up 是離腳多高，都以身高為 1。
static func _is_body(across: float, up: float) -> bool:
	if up < 0.0:
		return false
	if Vector2(across, (up - 0.91) * 0.85).length() < 0.078:
		return true
	if up < 0.28:
		return absf(across) < 0.1 and absf(across) > 0.02
	# 舉著手機的那隻手，手肘往外。
	var arm := 0.17 - absf(up - 0.66) * 0.35
	if up > 0.6 and up < 0.9 and absf(across - arm) < 0.04:
		return true
	return up < 0.82 and absf(across) < 0.15 - maxf(up - 0.74, 0.0) * 1.1
