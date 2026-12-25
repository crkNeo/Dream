class_name TdHazard
extends Node2D
## 地上的攻擊預告，時間到就生效。王的招式都用這個。

signal burst(hazard: TdHazard)

enum Shape { CIRCLE, SECTOR, LANE }

const BACK := TdWarning.BACK
const FILL := TdWarning.FILL
const EDGE := Color(1.0, 0.45, 0.35, 0.75)
## 生效前這麼久就停止跟著主角，才躲得掉。
const LOCK := 0.42

var shape := Shape.CIRCLE
var ground := Vector2.ZERO
var aim := Vector2.RIGHT
## 圓的半徑、扇形的半徑，或直線的長度。
var reach := 50.0
var half_angle := 1.0
var half_width := 14.0
var windup := 0.8
var damage := 10.0
var knockback := 180.0
## 為真時生效就會打人；直線衝撞由王自己判斷，設成否。
var hits := true
## 倒戈的敵人放的，不會打到主角，畫成粉紅色。
var is_safe := false
var follow: TdPlayer
var age := 0.0

var _is_done := false


func _init() -> void:
	z_index = -1


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	if _is_done:
		return
	age += delta
	if follow != null and age < windup - LOCK:
		ground = ground.lerp(follow.ground, 1.0 - exp(-7.0 * delta))
	position = TdMap.to_screen(ground).round()
	queue_redraw()
	if age >= windup:
		finish()


func finish() -> void:
	_is_done = true
	var player := get_tree().get_first_node_in_group("td_player") as TdPlayer
	if hits and player != null and covers(player.ground, player.radius):
		strike(player)
	burst.emit(self)
	queue_free()


## 王被打斷時收掉，不會生效。
func cancel() -> void:
	_is_done = true
	queue_free()


func strike(player: TdPlayer) -> void:
	var push := (player.ground - ground).normalized()
	var hit := HitInfo.new()
	hit.amount = damage
	hit.knockback = knockback
	if player.receive(hit, push if push != Vector2.ZERO else aim):
		Feel.freeze(0.06)
		Feel.shake(5.0)


func covers(at: Vector2, body: float) -> bool:
	var offset := at - ground
	match shape:
		Shape.CIRCLE:
			return offset.length() <= reach + body * 0.4
		Shape.SECTOR:
			if offset.length() > reach + body * 0.5:
				return false
			return offset.length() < 8.0 or absf(aim.angle_to(offset)) <= half_angle + 0.06
		_:
			var along := offset.dot(aim)
			var side := absf(offset.cross(aim))
			return along >= -body and along <= reach + body and side <= half_width + body * 0.6


func _draw() -> void:
	var part := clampf(age / windup, 0.0, 1.0)
	var back := TdWarning.SAFE if is_safe else BACK
	var fill := TdWarning.SAFE if is_safe else FILL
	var edge := Color(1.0, 0.6, 0.9, 0.4) if is_safe else EDGE
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	match shape:
		Shape.CIRCLE:
			draw_circle(Vector2.ZERO, reach, back)
			draw_circle(Vector2.ZERO, reach * part, fill)
			draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, edge, 1.5)
		Shape.SECTOR:
			draw_colored_polygon(_fan(reach), back)
			if part > 0.05:
				draw_colored_polygon(_fan(reach * part), fill)
			draw_polyline(_fan(reach), edge, 1.5)
		Shape.LANE:
			draw_colored_polygon(_lane(reach), back)
			if part > 0.05:
				draw_colored_polygon(_lane(reach * part), fill)
			# 圓和扇形都有框。少了框，在白地磚的燈下會看不清楚。
			var border := _lane(reach)
			border.append(border[0])
			draw_polyline(border, edge, 1.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _fan(size: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	for index: int in 25:
		var turn := lerpf(-half_angle, half_angle, index / 24.0)
		points.append(aim.rotated(turn) * size)
	return points


func _lane(length: float) -> PackedVector2Array:
	var side := aim.orthogonal() * half_width
	return PackedVector2Array([side, side + aim * length, -side + aim * length, -side])
