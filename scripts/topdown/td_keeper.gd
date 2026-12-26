class_name TdKeeper
extends TdEnemy
## 守著的：撐黑傘躲在同伴後面，替他們加護盾。先打倒牠，牠給的護盾會一起消失。

const SHIELD := 34.0
const CAST_REACH := 175.0
const CAST_EVERY := 6.0
const MOST := 3
const CAST_TIME := 0.9
const SWING_TIME := 0.6
const HIDE_GAP := 44.0

var _cast_left := 0.8
var _is_casting := false
var _guarded: Array[TdEnemy] = []


func make_keeper() -> void:
	kind = Kind.KEEPER
	max_health = 95.0
	radius = 10.0
	move_speed = 70.0
	damage = 10.0
	attack_range = 42.0
	strike_reach = 60.0
	strike_half_angle = deg_to_rad(50.0)
	windup_time = SWING_TIME
	recover_time = 0.9
	tall = 52.0


func tick(delta: float) -> void:
	_cast_left = maxf(_cast_left - delta, 0.0)
	super.tick(delta)
	if not is_alive() or is_charmed():
		_let_go()


func is_warning() -> bool:
	return not _is_casting and super.is_warning()


## 平常用傘打人的動作，只有加護盾時才是舉傘。影印機沒有另外畫，兩種都用同一組。
func show_frame(new_action: String, progress: float) -> void:
	if not sheet.actions.has("swing"):
		super.show_frame(new_action, progress)
	elif not _is_casting and new_action == "windup":
		super.show_frame("swing", progress * 0.35)
	elif not _is_casting and new_action == "strike":
		super.show_frame("swing", 0.5 + progress * 0.5)
	else:
		super.show_frame(new_action, progress)


## 舉傘比打人久。不改寫 windup_time，別的地方調過的倍率才不會被蓋掉。
func _pace() -> float:
	var is_slow := _is_casting and state == State.WINDUP
	return super._pace() * (SWING_TIME / CAST_TIME if is_slow else 1.0)


func _approach(delta: float, target: TdActor) -> void:
	_is_casting = false
	if is_charmed() or not target is TdPlayer:
		super._approach(delta, target)
		return
	if _cast_left <= 0.0 and not _needy().is_empty():
		_is_casting = true
		_enter(State.WINDUP)
		return
	var front := _nearest_friend()
	if front == null:
		# 同伴都倒了，只好自己上。
		super._approach(delta, target)
		return
	if target.ground != ground:
		aim = (target.ground - ground).normalized()
	var spot := front.ground + (front.ground - target.ground).normalized() * HIDE_GAP
	var offset := spot - ground
	if offset.length() < 12.0 or not map.fits(spot, wall_radius()):
		_is_waiting = true
		return
	var way := offset.normalized() if map.has_line(ground, spot) else map.path_direction(ground)
	var motion := way * move_speed * delta
	_walk_phase += motion.length() / 34.0
	shift(motion)


func _try_strike(player: TdPlayer) -> void:
	if not _is_casting:
		super._try_strike(player)
		return
	if _cast_left > 0.0:
		return
	_cast_left = CAST_EVERY
	for friend: TdEnemy in _needy().slice(0, MOST):
		friend.give_shield(SHIELD * toughness)
		_guarded.append(friend)
		shielded.emit(friend)


func _friends() -> Array[TdEnemy]:
	var found: Array[TdEnemy] = []
	for node: Node in get_tree().get_nodes_in_group("td_enemies"):
		var other := node as TdEnemy
		if other == null or other == self or other is TdKeeper or not other.is_alive():
			continue
		if other.is_charmed() or other.state == State.SLEEP:
			continue
		if other.ground.distance_to(ground) <= CAST_REACH and map.has_sight(ground, other.ground):
			found.append(other)
	return found


## 還沒有護盾的同伴。
func _needy() -> Array[TdEnemy]:
	var found: Array[TdEnemy] = []
	for friend: TdEnemy in _friends():
		if friend.shield <= 0.0:
			found.append(friend)
	return found


func _nearest_friend() -> TdEnemy:
	var best: TdEnemy = null
	for friend: TdEnemy in _friends():
		# 丟東西的自己就站在後面，躲在牠後面沒有意義。
		if friend is TdThrower:
			continue
		if best == null or friend.ground.distance_to(ground) < best.ground.distance_to(ground):
			best = friend
	return best


func _let_go() -> void:
	for friend: TdEnemy in _guarded:
		if is_instance_valid(friend):
			friend.drop_shield()
	_guarded.clear()
