class_name TdBeam
extends Node2D
## 不太亮的手電筒照出來的一道光：閃兩下，就熄了。燈泡從光裡飛出去。

const LIFE := 0.36
const REACH := 118.0
const HALF_ANGLE := 0.46
const WARM := Color(1.0, 0.86, 0.5)

var aim := Vector2.RIGHT

var _age := 0.0


func _init() -> void:
	# 光照在地上，壓在紅色預告下面。
	z_index = -2


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	# 接觸不良：亮、暗、再亮，然後慢慢熄掉。
	var part := _age / LIFE
	var glow := 0.25 if part > 0.2 and part < 0.34 else 1.0 - part * part
	if not Feel.flash_enabled:
		glow = 0.4 * (1.0 - part)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	# 三層疊起來，越靠中間、越靠近手電筒越亮。
	for layer: int in 3:
		var wide := HALF_ANGLE * (1.0 - layer * 0.28)
		var far := REACH * (1.0 - layer * 0.1)
		var points := PackedVector2Array([aim * 8.0])
		var tints := PackedColorArray([Color(WARM, glow * 0.2)])
		for step: int in 9:
			var angle := lerpf(-wide, wide, step / 8.0)
			points.append(aim.rotated(angle) * far)
			tints.append(Color(WARM, 0.0 if layer == 0 else glow * 0.07))
		draw_polygon(points, tints)
