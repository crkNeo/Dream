class_name DreamPrints
extends Node2D
## 一排濕腳印，走到那樣東西前面就沒有了。

const STRIDE := 17.0
const WET := Color(0.1, 0.16, 0.28, 0.5)
const SHINE := Color(0.62, 0.78, 0.95, 0.3)

## 地面座標。
var from := Vector2.ZERO
var to := Vector2.ZERO
var drop := Vector2.ZERO


func _init() -> void:
	# 和地面同一層。
	z_index = -3


func _draw() -> void:
	var way := from.direction_to(to)
	var steps := floori(from.distance_to(to) / STRIDE)
	for index: int in steps:
		var side := way.orthogonal() * (3.5 if index % 2 == 0 else -3.5)
		var at := from + way * STRIDE * index
		draw_set_transform_matrix(TdActor.GROUND_BASIS * Transform2D(way.angle(), at + side))
		draw_circle(Vector2(2.5, 0), 2.6, WET)
		draw_circle(Vector2(-3.0, 0), 2.0, WET)
		draw_circle(Vector2(3.0, -0.8), 0.9, SHINE)
	draw_set_transform_matrix(Transform2D.IDENTITY)
