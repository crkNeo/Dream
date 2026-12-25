class_name TdWhisper
extends Node2D
## 正在敵人之間傳開的那句悄悄話。本身看不見，只負責一個一個傳。

const HOP := 0.09

var skill: SkillWhisper

var _from := Vector2.ZERO
var _next: TdEnemy
var _told: Dictionary[int, bool] = {}
var _wait := 0.0


func start(from_skill: SkillWhisper, target: TdEnemy) -> void:
	skill = from_skill
	_from = skill.owner.ground
	_next = target


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = HOP
	if not is_instance_valid(_next) or not _next.is_alive():
		_next = _find(_from)
	if _next == null:
		_finish()
		return
	_tell(_next)
	if _told.size() >= skill.data.count:
		_finish()
		return
	_next = _find(_from)


func _tell(target: TdEnemy) -> void:
	var order := _told.size()
	_told[target.get_instance_id()] = true
	var push := (target.ground - _from).normalized()
	var hit := skill.make_hit()
	hit.charm += skill.data.charm_step * order * skill.links().power() * skill.cast_power
	skill.owner.whispered.emit(_from, target.ground, order)
	_from = target.ground
	skill.owner.deal(target, hit, push, skill.hitstop(0.04), 1.5)


func _find(from: Vector2) -> TdEnemy:
	return skill.nearest(from, from, skill.data.radius * TdMap.TILE, _told)


func _finish() -> void:
	set_physics_process(false)
	queue_free()
