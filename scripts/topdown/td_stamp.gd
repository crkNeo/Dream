class_name TdStamp
extends Node2D
## 從天而降的巨大印章。先看到影子，最後一瞬間才砸下來，不會一直擋住畫面。

const SHEET := preload("res://art/skills/stamp.png")
const INK := Color(0.36, 0.55, 1.0)
const DROP_HEIGHT := 230.0
## 最後這麼久才看得到章。
const DROP_TIME := 0.15
## 蓋完馬上變透明收走，底下的攻擊預告才看得到。命中停頓會讓落地那一格停久一點。
const HOLD := 0.02
const LIFT := 0.15
const GHOST := 0.55

var skill: SkillStamp
## 按下去時夜班鞋給的加成。
var stride := 0.0
var ground := Vector2.ZERO
var age := 0.0

var _has_landed := false
## 地上的影子要壓在攻擊預告下面，和章分開畫。
var _floor := Node2D.new()


func _init() -> void:
	_floor.z_index = -2
	_floor.draw.connect(_draw_floor)
	add_child(_floor)


func place_at(at: Vector2, map: TdMap) -> void:
	ground = at
	position = TdMap.to_screen(at).round()
	if map != null:
		position.y += map.drop_at(at)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	age += delta
	if not _has_landed and age >= skill.data.delay:
		_has_landed = true
		skill.land(ground, stride)
	if age >= skill.data.delay + HOLD + LIFT:
		queue_free()
	queue_redraw()
	_floor.queue_redraw()


func _draw() -> void:
	var left := skill.data.delay - age
	if left > DROP_TIME:
		return
	var high := DROP_HEIGHT * pow(clampf(left / DROP_TIME, 0.0, 1.0), 1.4)
	var gone := clampf((-left - HOLD) / LIFT, 0.0, 1.0)
	high += 40.0 * gone
	var size := SHEET.get_size()
	var corner := Vector2(-size.x * 0.5, 27.0 - size.y - high).round()
	var solid := 1.0 if -left <= HOLD else GHOST * (1.0 - gone)
	draw_texture(SHEET, corner, Color(1, 1, 1, solid))


func _draw_floor() -> void:
	if _has_landed:
		return
	var part := clampf(age / skill.data.delay, 0.0, 1.0)
	var reach := skill.reach()
	_floor.draw_set_transform_matrix(TdActor.GROUND_BASIS)
	var shade := Color(0.0, 0.0, 0.06, 0.5 * part)
	_floor.draw_circle(Vector2.ZERO, reach * lerpf(0.35, 0.95, part), shade)
	_floor.draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(INK, 0.3 + 0.5 * part), 1.5)
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)
