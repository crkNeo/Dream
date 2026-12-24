class_name TdBubble
extends Node2D
## 罩在敵人身上的護盾：一層淡藍色的泡泡，越薄越透明。

const RIM := Color(0.66, 0.62, 1.0)

var _clock := randf() * 5.0
var _pop := 0.0


func _init() -> void:
	z_index = 1


func _process(delta: float) -> void:
	_clock += delta
	var host := get_parent() as TdEnemy
	var is_on := host != null and host.shield > 0.0 and host.is_alive()
	_pop = move_toward(_pop, 1.0 if is_on else 0.0, delta * 7.0)
	visible = _pop > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var host := get_parent() as TdEnemy
	var left := clampf(host.shield / maxf(host.shield_full, 1.0), 0.0, 1.0)
	var size := Vector2(host.radius * 2.1 + 4.0, host.tall * 0.62 + 4.0)
	size *= 0.7 + 0.3 * _pop + 0.02 * sin(_clock * 4.0)
	var center := Vector2(0, -host.tall * 0.46)
	var points := PackedVector2Array()
	for index: int in 33:
		points.append(center + Vector2.from_angle(TAU * index / 32.0) * size)
	draw_colored_polygon(points.slice(0, 32), Color(RIM, (0.07 + 0.10 * left) * _pop))
	draw_polyline(points, Color(RIM, (0.35 + 0.55 * left) * _pop), 1.0)
	# 一道光斑慢慢繞著泡泡走。
	for index: int in 7:
		var turn := _clock * 1.6 + index * 0.11
		var at := (center + Vector2.from_angle(turn) * size * 0.94).round()
		draw_rect(Rect2(at, Vector2.ONE * 2.0), Color(1.0, 1.0, 1.0, 0.13 * index * _pop))
