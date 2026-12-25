class_name TdTicket
extends Node2D
## 飛出去的一張當票。黏上敵人之後開始倒數，時間到就引爆。

const SHEET := preload("res://art/skills/ticket.png")
const FRAMES := 8
const CELL := 24.0
const RADIUS := 6.0
const INK := Color(0.35, 0.95, 0.85)
## 同一隻身上第幾張，黏在哪裡。
const PINS: Array[Vector2] = [Vector2(-6, -20), Vector2(6, -27), Vector2(1, -13)]

var skill: SkillTicket
var heading := Vector2.RIGHT
var speed := 420.0
var order := 0
## 丟出去時夜班鞋給的加成。
var stride := 0.0
## 黏在誰身上。還在飛就是空的。
var target: TdActor
var fuse_left := 0.0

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
	if fuse_left > 0.0:
		_burn(delta)
	else:
		_fly(delta)
	queue_redraw()


func _fly(delta: float) -> void:
	var from := _ground
	_ground += heading * speed * delta
	_travelled += speed * delta
	_spin += delta * 22.0
	_trail.push_front(position)
	if _trail.size() > 8:
		_trail.pop_back()
	position = TdMap.to_screen(_ground)
	if _map != null and not _map.has_sight(from, _ground):
		_drop()
		return
	for actor: TdActor in skill.owner.living_enemies():
		# 用這一格走過的線段判斷，速度快也不會穿過去。
		var near := Geometry2D.get_closest_point_to_segment(actor.ground, from, _ground)
		if near.distance_to(actor.ground) <= actor.radius + RADIUS:
			_stick(actor)
			return
	if _travelled >= skill.data.reach * TdMap.TILE:
		_drop()


## 停頓留給引爆，黏上去的時候不停。
func _stick(actor: TdActor) -> void:
	var has_landed := skill.owner.deal(actor, skill.make_hit([], stride), heading, 0.0, 0.0)
	if not has_landed or not actor.is_alive():
		_drop()
		return
	target = actor
	fuse_left = skill.data.delay
	_trail.clear()
	_follow()
	skill.owner.ticket_stuck.emit(target.ground)


func _burn(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_alive():
		_drop()
		return
	_follow()
	fuse_left -= delta
	if fuse_left <= 0.0:
		_tear_all()


## 畫在敵人前面，跟著牠走。
func _follow() -> void:
	_ground = target.ground
	position = target.position + Vector2(0, 1)


## 第一張到時間時，同一隻身上的一起撕開。
func _tear_all() -> void:
	var stack: Array[TdTicket] = []
	for node: Node in get_parent().get_children():
		var other := node as TdTicket
		if other != null and other.target == target and not other.is_queued_for_deletion():
			stack.append(other)
	skill.owner.tickets_torn.emit(target.ground, stack.size())
	var more: Array[float] = [skill.data.after_step * (stack.size() - 1)]
	for other: TdTicket in stack:
		other._leave()
		if target.is_alive():
			var hit := skill.make_hit_of(skill.data.after_power, more, other.stride)
			skill.owner.deal(target, hit, heading, skill.hitstop(0.06), 3.0)


## 沒丟中，或黏著的敵人先倒下。
func _drop() -> void:
	skill.owner.ticket_lost.emit(_ground)
	_leave()


func _leave() -> void:
	set_physics_process(false)
	queue_free()


func _draw() -> void:
	if fuse_left > 0.0:
		_draw_stuck()
		return
	var lift := 20.0
	for index: int in range(_trail.size() - 1, 0, -1):
		var part := 1.0 - float(index) / 9.0
		var from := _trail[index] - position + Vector2(0, -lift)
		var to := _trail[index - 1] - position + Vector2(0, -lift)
		draw_line(from.round(), to.round(), Color(INK, part * 0.5), part * 4.0)
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_paper(Vector2(0, -lift), posmod(int(_spin), FRAMES), Color.WHITE)


## 越接近引爆閃得越快。
func _draw_stuck() -> void:
	var part := 1.0 - fuse_left / skill.data.delay
	var glow := maxf(sin(part * part * 34.0), 0.0) * (0.35 + 0.65 * part)
	var at := PINS[order % PINS.size()]
	if glow > 0.3:
		draw_circle(at, 5.0 + 5.0 * part, Color(INK, glow * 0.45))
	_draw_paper(at, 1 + order % 3, Color.WHITE.lerp(INK * 1.4, glow * 0.7))


func _draw_paper(at: Vector2, frame: int, tint: Color) -> void:
	var corner := (at - Vector2.ONE * CELL * 0.5).round()
	var source := Rect2(frame * CELL, 0, CELL, CELL)
	draw_texture_rect_region(SHEET, Rect2(corner, Vector2.ONE * CELL), source, tint)
