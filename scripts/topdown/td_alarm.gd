class_name TdAlarm
extends Node2D
## 砸在地上的鬧鐘，震完三次就停。

const SHEET := preload("res://art/skills/alarm.png")
const SILVER := Color(0.86, 0.95, 1.0)
## 響完之後多久淡掉。
const FADE := 0.35

var skill: SkillAlarm
## 按下去時夜班鞋給的加成。
var stride := 0.0
var ground := Vector2.ZERO
var age := 0.0

var _beats := 0
## 地上的圈要壓在攻擊預告下面，和鬧鐘分開畫。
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
	while _beats < skill.data.count and age >= skill.data.delay * _beats:
		skill.shake(ground, _beats, stride)
		_beats += 1
	if age >= _last() + FADE:
		queue_free()
	queue_redraw()
	_floor.queue_redraw()


## 最後一次震在什麼時候。
func _last() -> float:
	return skill.data.delay * (skill.data.count - 1)


func _draw() -> void:
	# 每震一次就跳起來一下。
	var since := fmod(minf(age, _last() + skill.data.delay * 0.99), skill.data.delay)
	var calm := maxf(1.0 - since * 3.5, 0.0)
	var hop := roundf(9.0 * sin(minf(since / 0.2, 1.0) * PI))
	var fade := clampf(1.0 - (age - _last()) / FADE, 0.0, 1.0)
	var size := SHEET.get_size()
	var tilt := roundf(sin(since * 75.0) * 2.5 * calm)
	var corner := Vector2(-size.x * 0.5 + tilt, 7.0 - size.y - hop).round()
	draw_texture(SHEET, corner, Color(1, 1, 1, fade))


## 銀白虛線圈：下一次會震到這裡。用虛線，和紅色的預告分得開。
func _draw_floor() -> void:
	if _beats >= skill.data.count:
		return
	var wide := skill.ring_of(_beats)
	_floor.draw_set_transform_matrix(TdActor.GROUND_BASIS)
	for index: int in 20:
		var from := TAU * index / 20.0 - age * 0.6
		_floor.draw_arc(Vector2.ZERO, wide, from, from + TAU / 40.0, 4, Color(SILVER, 0.5), 1.5)
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)
