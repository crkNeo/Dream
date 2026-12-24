class_name TdPhantom
extends Sprite2D
## 半血後從四面八方踩下來的腳：從天上落下，踩完就消失。

const DROP := 0.2
const STAY := 0.3

var sheet: FigureSheet
var heading := Vector2.RIGHT
var windup := 0.9

var _age := 0.0


func _ready() -> void:
	centered = false
	region_enabled = true
	texture = sheet.color
	region_rect = sheet.region("stomp", 6, FigureSheet.direction_of(heading))
	visible = false


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	var left := windup - _age
	visible = left < DROP
	if left < -STAY:
		queue_free()
		return
	var height := pow(clampf(left / DROP, 0.0, 1.0), 2.0) * 150.0
	# 踩下去的那隻腳在身體前面，往回挪才會對準圓心。
	var back := TdMap.to_screen(heading * 20.0)
	offset = -sheet.origin - back - Vector2(0, height)
	self_modulate.a = clampf((left + STAY) / STAY, 0.0, 1.0)
