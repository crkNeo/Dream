class_name TdThrower
extends TdEnemy
## 丟東西的：背著一袋鞋，站遠處丟。靠近牠就會往後退，要主動追過去打。

const TOO_CLOSE := 105.0
const COMFORT := 155.0
const BLAST := 27.0
const RETREAT := 1.2
const TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2]
## 丟的位置會抓一點提前量，一直往同方向跑也會被丟到。
const LEAD := 0.3

var _has_thrown := false
var _aim_at: TdActor


func make_thrower() -> void:
	kind = Kind.THROWER
	max_health = 45.0
	move_speed = 84.0
	damage = 9.0
	attack_range = 205.0
	windup_time = 0.6
	strike_time = 0.3
	recover_time = 1.5
	tall = 34.0


func is_warning() -> bool:
	return false


func _approach(delta: float, target: TdActor) -> void:
	if not target.is_alive():
		return
	var offset := target.ground - ground
	var gap := offset.length()
	var sees := map.has_sight(ground, target.ground)
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	# 被貼近時先退一段再丟，退不動就直接丟。
	var patience := RETREAT if gap < TOO_CLOSE and _can_back_off() else 0.35
	if sees and gap <= attack_range and state_time >= patience:
		_aim_at = target
		_has_thrown = false
		_enter(State.WINDUP)
		return
	if sees and gap < TOO_CLOSE:
		_back_off(delta)
	elif not sees or gap > COMFORT:
		var heading := aim if _has_wide_line(target.ground) else map.path_direction(ground)
		_step(heading, delta)
	else:
		_is_waiting = true


## 往後退，被擋住就往旁邊繞。
func _back_off(delta: float) -> void:
	var way := _way_back()
	if way == Vector2.ZERO:
		_is_waiting = true
	else:
		_step(way, delta)


func _way_back() -> Vector2:
	for turn: float in TURNS:
		var way := (-aim).rotated(turn)
		if map.fits(ground + way * 22.0, wall_radius()):
			return way
	return Vector2.ZERO


func _can_back_off() -> bool:
	return _way_back() != Vector2.ZERO


func _step(way: Vector2, delta: float) -> void:
	var haste := 1.5 if is_charmed() else 1.0
	var motion := way * move_speed * haste * delta
	_walk_phase += motion.length() / 30.0
	shift(motion)


func _try_strike(player: TdPlayer) -> void:
	if _has_thrown or not is_instance_valid(_aim_at) or not _aim_at.is_alive():
		return
	_has_thrown = true
	var spot := _aim_at.ground
	if _aim_at is TdPlayer:
		var ahead := player.move_direction * player.tuning.speed_px() * LEAD
		spot = map.move_circle(spot, ahead, 4.0)
	var lob := TdLob.new()
	lob.from = ground + aim * 8.0
	lob.to = spot
	lob.time = 0.72 + ground.distance_to(spot) / 700.0
	lob.reach = BLAST
	lob.thrower = self
	lob.is_friendly = is_charmed()
	lob.damage = damage
	if is_charmed():
		lob.damage = Damage.base_amount(player.tuning.weapon_damage, Damage.TRAITOR_POWER)
	get_parent().add_child(lob)
