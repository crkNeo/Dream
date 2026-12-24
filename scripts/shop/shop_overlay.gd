class_name ShopOverlay
extends ShopView
## 鋪子平常的畫面資訊：第幾晚、手上有什麼、現在能做什麼。

var shop: Shop


func _ready() -> void:
	visible = true


func _draw() -> void:
	if shop.is_viewing():
		return
	write(Vector2(14, 24), "第 %d 晚" % Story.night, 16, CREAM, serif())
	var owned := "%d 元　%d 碎屑" % [Story.money, Story.shards]
	if Story.talent_points > 0:
		owned += "　%d 天賦點" % Story.talent_points
	write(Vector2(14, 42), owned, 11, DIM)
	if Story.has_shoes:
		write(Vector2(14, 58), "穿著：夜班鞋", 11, Color(1.0, 0.62, 0.62, 0.9))
	if shop.hint != "":
		write_center(Rect2(0, 350, 640, 20), shop.hint, 12, GOLD)
	if shop.near != &"" and not shop.is_busy:
		var spot: Vector2 = shop.spots()[shop.near]
		var at := ShopActor.to_screen(spot) + Vector2(0, -66)
		if shop.near == &"dream":
			at.y -= 28.0
		var text := "%s　%s" % [confirm_name(), shop.label_of(shop.near)]
		var width := ThemeDB.fallback_font.get_string_size(text, 0, -1, 12).x + 16.0
		at.x = clampf(at.x, width * 0.5 + 6.0, 634.0 - width * 0.5)
		at.y = maxf(at.y, 26.0)
		var box := Rect2(at - Vector2(width * 0.5, 13), Vector2(width, 19))
		draw_rect(box, Color(0.05, 0.03, 0.07, 0.86))
		draw_rect(box, Color(GOLD, 0.7), false, 0.8)
		write_center(Rect2(box.position + Vector2(0, 13.5), box.size), text, 12, CREAM)
