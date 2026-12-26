class_name TdMinimap
extends Control
## 小地圖。只在探索到新地方時重畫，主角的位置由 TdHud 畫。

const BOX := Vector2(152, 80)

var map: TdMap


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, BOX), Color(0.06, 0.04, 0.1, 0.6))
	if map == null or map.size == Vector2i.ZERO:
		return
	var dot := maxf(1.0, unit() * 1.3)
	for y: int in map.size.y:
		for x: int in map.size.x:
			var cell := Vector2i(x, y)
			if map.is_walkable(cell) and map.is_seen(cell):
				var at := locate(TdMap.cell_center(cell))
				draw_rect(Rect2(at, Vector2.ONE * dot), Color(0.62, 0.58, 0.82, 0.9))


## 一格在小地圖上的大小。
func unit() -> float:
	var total := float(map.size.x + map.size.y)
	return minf((BOX.x - 8.0) / total, (BOX.y - 8.0) / (total * 0.5))


func locate(ground: Vector2) -> Vector2:
	var scale_px := unit()
	var at := TdMap.to_screen(ground / TdMap.TILE) * scale_px
	var width := (map.size.x + map.size.y) * scale_px
	var height := width * 0.5
	var corner := (BOX - Vector2(width, height)) * 0.5
	return corner + at + Vector2(map.size.y * scale_px, 0.0)
