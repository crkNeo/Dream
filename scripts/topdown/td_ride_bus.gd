class_name TdRideBus
extends Node2D
## 技能「公車折返」開出去的小公車。去的路上每個敵人撞一次，回來再撞一次。

const SHEET := preload("res://art/skills/bus.png")
const TURNS := 16
const CELL := Vector2(60, 56)
const FOOT := Vector2(30, 34)
const SPEED := 430.0
const TRAIL := Color(0.45, 0.9, 0.82)

var skill: Skill
var heading := Vector2.RIGHT
var reach := 256.0
## 車身多寬，地面座標。
var wide := 19.0
var is_back := false

var _map: TdMap
var _from := Vector2.ZERO
var _ground := Vector2.ZERO
var _travelled := 0.0
var _hit: Array[TdActor] = []
var _riders: Array[TdActor] = []
var _trail: Array[Vector2] = []
var _boost := 0.0


func start(at: Vector2, map: TdMap) -> void:
	_map = map
	_from = at
	_ground = at
	_boost = skill.stride
	position = TdMap.to_screen(at)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	var way := -heading if is_back else heading
	var before := _ground
	_ground += way * SPEED * delta
	_travelled += SPEED * delta
	_trail.push_front(position)
	if _trail.size() > 9:
		_trail.pop_back()
	position = TdMap.to_screen(_ground).round()
	queue_redraw()
	if not is_back and _map != null and not _map.has_sight(before, _ground):
		_ground = before
		_turn()
		return
	for actor: TdActor in skill.owner.living_enemies():
		if actor in _hit:
			continue
		var near := Geometry2D.get_closest_point_to_segment(actor.ground, before, _ground)
		if near.distance_to(actor.ground) <= actor.radius + wide:
			_hit.append(actor)
			skill.owner.deal(actor, skill.make_hit([], _boost), way, skill.hitstop(0.05), 2.0)
			if is_back and _can_carry(actor):
				_riders.append(actor)
	for rider: TdActor in _riders:
		if is_instance_valid(rider) and rider.is_alive():
			rider.shift(way * SPEED * delta)
	if is_back and _travelled >= reach:
		queue_free()
	elif not is_back and _travelled >= reach:
		_turn()


## 烙印「末班車」：回程帶著敵人走。王和守門的太重，帶不動。
func _can_carry(actor: TdActor) -> bool:
	var enemy := actor as TdEnemy
	return enemy != null and enemy.kind != TdEnemy.Kind.GUARD \
		and skill.data.id in skill.owner.branded


func _turn() -> void:
	is_back = true
	reach = _ground.distance_to(_from)
	_travelled = 0.0
	_hit.clear()


func _draw() -> void:
	for index: int in range(_trail.size() - 1, 0, -1):
		var part := 1.0 - float(index) / 10.0
		for side: float in [-5.0, 5.0]:
			var off := Vector2(0, side - 2.0)
			draw_line(
				(_trail[index] - position + off).round(), (_trail[index - 1] - position + off).round(),
				Color(TRAIL, part * 0.7), 2.0 + part * 2.0
			)
	var way := -heading if is_back else heading
	var turn := posmod(roundi(way.angle() / TAU * TURNS), TURNS)
	draw_texture_rect_region(SHEET, Rect2(-FOOT, CELL), Rect2(Vector2(turn * CELL.x, 0), CELL))
