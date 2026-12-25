class_name TdBar
extends Node2D
## 敵人頭上的體力條。不受光影影響。


func _draw() -> void:
	var host := get_parent() as TdEnemy
	if host == null or not host.is_alive():
		return
	var charm := host.charm_ratio()
	var is_calm := host.panic_count() == 0 and charm <= 0.0 and host.shield <= 0.0
	if host.health >= host.max_health and not host.is_guard and is_calm:
		return
	var width := 56.0 if host.is_guard else 28.0
	var top := -host.tall - 14.0
	draw_rect(Rect2(-width * 0.5 - 1.0, top, width + 2.0, 4), Color(0, 0, 0, 0.6))
	var filled := width * host.health / host.max_health
	draw_rect(Rect2(-width * 0.5, top + 1.0, filled, 2), Color(0.95, 0.42, 0.42))
	if host.shield > 0.0:
		var covered := width * host.shield / maxf(host.shield_full, 1.0)
		draw_rect(Rect2(-width * 0.5, top + 1.0, covered, 2), Color(0.66, 0.66, 1.0))
	# 恐慌層數：每層一格紫色，第 11 層起疊在上面變亮。
	for index: int in host.panic_count():
		var at := Vector2(-width * 0.5 + (index % 10) * 3.0, top + 5.0)
		draw_rect(Rect2(at - Vector2.ONE * 0.5, Vector2(3, 4)), Color(0, 0, 0, 0.6))
		var tint := Color(0.78, 0.5, 1.0) if index < 10 else Color(1.0, 0.88, 1.0)
		draw_rect(Rect2(at, Vector2(2, 3)), tint)
	# 著迷：累積時往右長，倒戈時變成剩下的時間。
	if charm > 0.0:
		var tint := Color(1.0, 0.72, 0.86) if host.is_in_love() else Color(1.0, 0.36, 0.62)
		draw_rect(Rect2(-width * 0.5 - 1.0, top - 4.0, width + 2.0, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-width * 0.5, top - 3.0, width * minf(charm, 1.0), 2), tint)
