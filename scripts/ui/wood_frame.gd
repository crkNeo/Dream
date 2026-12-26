class_name WoodFrame
extends RefCounted
## 鋪子的共用外框：木邊、銅角、鑰匙孔牌。四個角不變形，邊和裡面拉長。
## 圖是平滑的大圖，要畫在有開縮圖層的那一層（ShopView._add_under）。

const PATH := "res://art/ui/frame.png"
## 原圖上，一個角多大、木邊多厚、鑰匙孔牌在哪裡。
const CORNER := 192.0
const RIM := 80.0
const PLATE := Rect2(540, 6, 112, 68)
## 畫面的一個單位裝得下多少原圖。
const SCALE := 0.16


## outer 是木邊的外緣。
static func draw(on: CanvasItem, outer: Rect2, has_plate := true, tint := Color.WHITE) -> void:
	var art := ShopView.smooth(PATH)
	var full := art.get_size()
	var corner := minf(CORNER * SCALE, minf(outer.size.x, outer.size.y) * 0.5)
	# 中間拆成左右兩半，跳過鑰匙孔。用整段原圖，明暗才接得上兩邊的角。
	var half := outer.size.x * 0.5 - corner
	var middle := outer.get_center().x
	var hole := PLATE.position.x
	var past := PLATE.end.x
	var cols: Array[Vector4] = [
		Vector4(0.0, CORNER, outer.position.x, corner),
		Vector4(CORNER, hole - CORNER, middle - half, half),
		Vector4(past, full.x - CORNER - past, middle, half),
		Vector4(full.x - CORNER, CORNER, outer.end.x - corner, corner),
	]
	var rows: Array[Vector4] = [
		Vector4(0.0, CORNER, outer.position.y, corner),
		Vector4(CORNER, full.y - CORNER * 2.0, outer.position.y + corner,
			outer.size.y - corner * 2.0),
		Vector4(full.y - CORNER, CORNER, outer.end.y - corner, corner),
	]
	on.draw_rect(Rect2(outer.position + Vector2(5, 8), outer.size), Color(0, 0, 0, 0.35 * tint.a))
	for x: Vector4 in cols:
		for y: Vector4 in rows:
			var box := Rect2(x.z, y.z, x.w, y.w)
			if box.has_area():
				on.draw_texture_rect_region(art, box, Rect2(x.x, y.x, x.y, y.y), tint)
	if has_plate:
		plate(on, Vector2(outer.get_center().x, outer.position.y + 6.0), SCALE)


## 鑰匙孔牌，at 是正中間。
static func plate(on: CanvasItem, at: Vector2, size: float) -> void:
	var box := Rect2(at - PLATE.size * size * 0.5, PLATE.size * size)
	on.draw_texture_rect_region(ShopView.smooth(PATH), box, PLATE)
