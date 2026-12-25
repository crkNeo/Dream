class_name TdBulb
extends Node2D
## 飛出去的一顆小燈泡。

const SHEET := preload("res://art/skills/bulb.png")
const FRAMES := 8
const CELL := 24.0
const RADIUS := 5.0
## 用紫色。暖色會和紅色預告混在一起。
const TRAIL := Color(0.62, 0.42, 0.95)

var skill: Skill
var heading := Vector2.RIGHT
var speed := 460.0
var reach := 220.0

var _map: TdMap
var _ground := Vector2.ZERO
var _travelled := 0.0
var _spin := randf() * FRAMES
var _trail: Array[Vector2] = []


func start(at: Vector2, map: TdMap) -> void:
	_map = map
	_ground = at
	position = TdMap.to_screen(at)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	var motion := heading * speed * delta
	var from := _ground
	_ground += motion
	_travelled += motion.length()
	_spin += delta * 26.0
	_trail.push_front(position)
	if _trail.size() > 11:
		_trail.pop_back()
	position = TdMap.to_screen(_ground)
	queue_redraw()
	if _map != null and not _map.has_sight(from, _ground):
		_finish()
		return
	for actor: TdActor in skill.owner.living_enemies():
		# 用這一格走過的線段判斷，速度快也不會穿過去。
		var near := Geometry2D.get_closest_point_to_segment(actor.ground, from, _ground)
		if near.distance_to(actor.ground) <= actor.radius + RADIUS:
			skill.owner.deal(actor, skill.make_hit(), heading, skill.hitstop(0.04), 1.0)
			_finish()
			return
	if _travelled >= reach:
		_finish()


func _finish() -> void:
	set_physics_process(false)
	skill.owner.bulb_broke.emit(_ground, heading)
	queue_free()


func _draw() -> void:
	# 快落地時慢慢往下掉。
	var lift := 20.0 * (1.0 - pow(_travelled / reach, 3.0))
	# 拖尾：外層紫、內層白，越遠越細。
	for is_core: bool in [false, true]:
		for index: int in range(_trail.size() - 1, 0, -1):
			var part := 1.0 - float(index) / 12.0
			var from := _trail[index] - position + Vector2(0, -lift)
			var to := _trail[index - 1] - position + Vector2(0, -lift)
			var tint := Color(1.0, 0.95, 0.88, part * 0.8) if is_core else Color(TRAIL, part * 0.75)
			draw_line(from.round(), to.round(), tint, part * (2.5 if is_core else 7.0))
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 3.0, Color(0, 0, 0, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var frame := posmod(int(_spin), FRAMES)
	var corner := Vector2(-CELL * 0.5, -lift - CELL * 0.5).round()
	draw_texture_rect_region(
		SHEET, Rect2(corner, Vector2.ONE * CELL), Rect2(frame * CELL, 0, CELL, CELL)
	)
