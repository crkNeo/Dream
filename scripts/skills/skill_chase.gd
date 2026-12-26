class_name SkillChase
extends Skill
## 貼背追擊：連續閃到不同敵人背後各砍一刀。恐慌疊越多，這一刀越痛。

const HOP_TIME := 0.13
const PANIC_BONUS := 0.1
## 同一個敵人第二刀起，傷害打折、只疊 1 層。
const REPEAT_POWER := -0.5

var _targets: Array[TdEnemy] = []
var _done := 0
## 砍過的位置，最後一起炸開。
var _marks: Array[Vector2] = []
var _struck: Dictionary[int, int] = {}
## 這一輪有沒有砍倒人，烙印後用。
var _has_felled := false


func refusal() -> String:
	return "附近沒有敵人" if _find_targets().is_empty() else ""


func begin() -> void:
	_targets = _find_targets()
	_done = 0
	_marks.clear()
	_struck.clear()
	_has_felled = false
	released = true
	owner.protect(0.12)


func tick(_delta: float) -> bool:
	owner.protect(0.12)
	while _done < _targets.size() and owner.state_time >= _done * HOP_TIME:
		_hop(_targets[_done])
		_done += 1
		if Feel.is_frozen():
			break
	if _done >= _targets.size() and owner.state_time >= _targets.size() * HOP_TIME + 0.04:
		_finish()
	return owner.state_time >= length()


func can_cancel() -> bool:
	return _done >= _targets.size()


func abort() -> void:
	_finish()
	_targets.clear()


## 收刀：前面砍過的地方同時炸開。只是畫面，傷害在砍的時候已經算完。
func _finish() -> void:
	if not _marks.is_empty():
		owner.chase_finished.emit(_marks.duplicate())
		_marks.clear()
	if _has_felled and data.id in owner.branded:
		cooldown_left = 0.0


func length() -> float:
	return _targets.size() * HOP_TIME + data.recovery


func pose() -> String:
	return "attack_1" if _done % 2 == 1 else "attack_2"


func progress() -> float:
	var since := owner.state_time - maxf(_done - 1.0, 0.0) * HOP_TIME
	return clampf(0.42 + since / HOP_TIME * 0.2, 0.42, 0.95)


func _hop(target: TdEnemy) -> void:
	# 前一刀的恐慌可能已經讓牠倒下。
	if not is_instance_valid(target) or not target.is_alive():
		var others := _find_targets()
		if others.is_empty():
			return
		target = others[0]
	var repeats: int = _struck.get(target.get_instance_id(), 0)
	_struck[target.get_instance_id()] = repeats + 1
	var from := owner.ground
	# 同一個敵人第二次以後，換到另一側砍。
	var spot := _behind(target, 2.1 * repeats)
	# 先通知再移動，殘影才會留在原地。
	owner.hopped.emit(from, spot, target.ground)
	owner.place(spot)
	var toward := (target.ground - spot).normalized()
	owner.aim = toward if toward != Vector2.ZERO else owner.aim
	var more: Array[float] = [target.panic_count() * PANIC_BONUS]
	if not _marks.has(target.ground):
		_marks.append(target.ground)
	var is_last := _done == _targets.size() - 1
	if repeats > 0:
		more.append(REPEAT_POWER)
	var hit := make_hit(more)
	if repeats > 0:
		hit.panic = 1
	var stop := 0.08 if is_last else 0.045
	var has_landed := owner.deal(target, hit, owner.aim, stop, 5.0 if is_last else 3.0)
	_has_felled = _has_felled or (has_landed and not target.is_alive())
	if target is TdDouble:
		# 砍到假的就停在這裡，不會自動換下一個，不然亂按也找得到真的。
		_targets.resize(_done + 1)


## 敵人背後站不下時，改找旁邊。
func _behind(target: TdEnemy, start: float) -> Vector2:
	var gap := target.radius + owner.radius + 5.0
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.1, -2.1, PI]:
		var spot := target.ground - target.aim.rotated(start + turn) * gap
		if owner.map == null:
			return spot
		if not owner.map.fits(spot, owner.wall_radius()):
			continue
		# 躲在門裡的王，腳下那格走不進去，只看中間有沒有隔著房子。
		var is_shut_in := not owner.map.is_walkable(TdMap.cell_of(target.ground))
		if owner.map.has_line(target.ground, spot):
			return spot
		if is_shut_in and owner.map.has_sight(target.ground, spot):
			return spot
	return owner.ground


func _find_targets() -> Array[TdEnemy]:
	var found: Array[TdEnemy] = []
	var allies: Array[TdEnemy] = []
	for actor: TdActor in owner.living_enemies():
		var enemy := actor as TdEnemy
		if enemy == null or enemy.ground.distance_to(owner.ground) > data.reach * TdMap.TILE:
			continue
		if owner.map == null or owner.map.has_sight(owner.ground, enemy.ground):
			if enemy.is_charmed():
				allies.append(enemy)
			else:
				found.append(enemy)
	# 正在幫忙的叛徒不砍，除非附近只剩他。
	if found.is_empty():
		found = allies
	# 近的、游標方向的先砍。
	found.sort_custom(func(a: TdEnemy, b: TdEnemy) -> bool: return _rank(a) < _rank(b))
	found = found.slice(0, data.count)
	# 敵人不夠多就輪流再砍，單挑王的時候才不會只有一刀。
	var different := found.size()
	while different > 0 and found.size() < data.count:
		found.append(found[found.size() - different])
	return found


func _rank(enemy: TdEnemy) -> float:
	var offset := enemy.ground - owner.ground
	return offset.length() * (1.4 - 0.4 * offset.normalized().dot(owner.look))
