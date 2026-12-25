class_name TdBell
extends Node2D
## 留在地上的櫃台鈴，過一會兒自己再響一次。

const SHEET := preload("res://art/skills/bell.png")
const BRASS := Color(1.0, 0.8, 0.36)
## 響完之後多久淡掉。
const FADE := 0.35

var skill: SkillBell
## 按下去時夜班鞋給的加成。
var stride := 0.0
var ground := Vector2.ZERO
var age := 0.0

var _has_echoed := false
## 地上的圈要壓在攻擊預告下面，和鈴分開畫。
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
	if not _has_echoed and age >= skill.data.delay:
		_has_echoed = true
		skill.ring(ground, true, stride)
	if age >= skill.data.delay + FADE:
		queue_free()
	queue_redraw()
	_floor.queue_redraw()


func _draw() -> void:
	# 剛響完抖得最厲害。
	var since := age - skill.data.delay if _has_echoed else age
	var shake := roundf(sin(since * 70.0) * 2.5 * maxf(1.0 - since * 3.0, 0.0))
	var fade := clampf(1.0 - (age - skill.data.delay) / FADE, 0.0, 1.0)
	var size := SHEET.get_size()
	var corner := Vector2(-size.x * 0.5 + shake, -size.y + 7.0).round()
	draw_texture(SHEET, corner, Color(1, 1, 1, fade))


## 金色虛線圈：第二響會打到這裡。用虛線，和紅色的預告分得開。
func _draw_floor() -> void:
	if _has_echoed:
		return
	var reach := skill.reach()
	var part := clampf(age / skill.data.delay, 0.0, 1.0)
	_floor.draw_set_transform_matrix(TdActor.GROUND_BASIS)
	for index: int in 20:
		var from := TAU * index / 20.0 + age * 0.5
		var tint := Color(BRASS, 0.2 + 0.4 * part)
		_floor.draw_arc(Vector2.ZERO, reach, from, from + TAU / 40.0, 4, tint, 1.5)
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)
