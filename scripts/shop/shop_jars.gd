class_name ShopJars
extends Node2D
## 架子四欄三列，收押的夢一格一罐，發著光。

const ORIGIN := Vector3(11, 21.5, 27)

var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var kept := Story.kept()
	for index: int in mini(kept.size(), Story.SHELF_SIZE):
		var column := 3 - index % 4
		var row := 2 - index / 4
		var ground := Vector2(ORIGIN.x, ORIGIN.y + column * 24.0)
		var at := ShopActor.to_screen(ground) - Vector2(0, ORIGIN.z + row * 19.6)
		var tint := Color(1.0, 0.36, 0.42) if kept[index].is_main else Color(0.62, 0.55, 1.0)
		var pulse := 0.75 + 0.25 * sin(_clock * 2.2 + index)
		draw_circle(at + Vector2(0, -6), 11.0, Color(tint, 0.16 * pulse))
		draw_rect(Rect2(at + Vector2(-4.5, -11), Vector2(9, 11)), Color(0.75, 0.85, 0.95, 0.28))
		draw_circle(at + Vector2(0, -5), 3.4, Color(tint, 0.9 * pulse))
		draw_circle(at + Vector2(0, -5.5), 1.5, Color(1.0, 0.95, 0.9, 0.9 * pulse))
		draw_rect(Rect2(at + Vector2(-3.5, -13), Vector2(7, 2.2)), Color(0.55, 0.38, 0.24))
