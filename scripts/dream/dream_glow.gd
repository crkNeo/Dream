class_name DreamGlow
extends Node2D
## 燈泡周圍的光暈。

var lift := 0.0
var reach := 30.0
var color := Color.WHITE


func _draw() -> void:
	var corner := Vector2(-reach, -lift - reach - 1.0)
	draw_rect(Rect2(corner, Vector2.ONE * reach * 2.0), Color(color, 1.0))
