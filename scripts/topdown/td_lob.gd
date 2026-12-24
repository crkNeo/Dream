class_name TdLob
extends Node2D
## 丟過來的一隻鞋。落地的地方先出現紅圈，倒戈的敵人丟的是粉紅圈，不會打到主角。

const SHEET := preload("res://art/skills/shoe.png")
const FRAMES := 8
const CELL := 24.0
const START_HEIGHT := 42.0

var from := Vector2.ZERO
var to := Vector2.ZERO
var time := 0.9
var reach := 27.0
var damage := 9.0
var is_friendly := false
var thrower: TdThrower

var _age := 0.0
var _hazard: TdHazard


func _ready() -> void:
	position = TdMap.to_screen(from)
	_hazard = TdHazard.new()
	_hazard.ground = to
	_hazard.position = TdMap.to_screen(to).round()
	_hazard.reach = reach
	_hazard.windup = time
	_hazard.damage = damage
	_hazard.knockback = 90.0
	_hazard.hits = not is_friendly
	_hazard.is_safe = is_friendly
	_hazard.burst.connect(_land)
	get_parent().add_child.call_deferred(_hazard)


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	_age += delta
	var part := clampf(_age / time, 0.0, 1.0)
	position = TdMap.to_screen(from.lerp(to, part)).round()
	queue_redraw()


## 落地。倒戈的鞋打敵人；一般的鞋也會打到旁邊的叛徒。
func _land(_done: TdHazard) -> void:
	var group := &"td_enemies" if is_friendly else TdEnemy.CHARMED
	for node: Node in get_tree().get_nodes_in_group(group):
		var enemy := node as TdEnemy
		if enemy == null or enemy == thrower or not enemy.is_alive():
			continue
		if enemy.is_charmed() == is_friendly:
			continue
		if enemy.ground.distance_to(to) <= reach + enemy.radius * 0.6:
			_bonk(enemy)
	if is_instance_valid(thrower):
		thrower.landed.emit(to)
	queue_free()


func _bonk(enemy: TdEnemy) -> void:
	var push := (enemy.ground - from).normalized()
	var hit := HitInfo.new()
	hit.amount = damage
	hit.knockback = 90.0
	hit.staggers = is_friendly
	if enemy.receive(hit, push) and is_instance_valid(thrower):
		thrower.struck_kin.emit(enemy, hit, push)


func _draw() -> void:
	var part := clampf(_age / time, 0.0, 1.0)
	var height := START_HEIGHT * (1.0 - part) + sin(part * PI) * 62.0
	draw_set_transform_matrix(TdActor.GROUND_BASIS)
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var frame := posmod(int(_age * 15.0), FRAMES)
	var corner := Vector2(-CELL * 0.5, -height - CELL * 0.5).round()
	var source := Rect2(frame * CELL, 0, CELL, CELL)
	draw_texture_rect_region(SHEET, Rect2(corner, Vector2.ONE * CELL), source)
