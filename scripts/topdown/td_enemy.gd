class_name TdEnemy
extends TdActor
## 斜俯視敵人：看到主角才醒，會繞過牆，也會互相讓開形成包圍。
## 這裡是共同部分，加上靠近揮擊的影子、直線衝撞的長角獸和守門人。
## 丟東西的在 td_thrower.gd，守著的在 td_keeper.gd，王在 td_boss.gd。

signal charged
## 恐慌每半秒結算一次的傷害。
signal panic_hurt(amount: float)
signal charm_started
signal charm_ended
## 敵人打到敵人，或守門的打自己。
signal struck_kin(target: TdEnemy, hit: HitInfo, push: Vector2)
## 丟出去的東西落地。
signal landed(at: Vector2)
## 替同伴加上護盾。
signal shielded(friend: TdEnemy)
signal shield_broken

enum Kind { SHADE, BEAST, GUARD, THROWER, KEEPER }
enum State { SLEEP, APPROACH, WINDUP, STRIKE, RECOVER, STAGGER, DEAD, SWOON }

## 被打斷後多久之內不會再被打斷。
const STEADY := 1.4
const GUARD_STEADY := 3.0
const WAKE_RANGE := 230.0
## 倒戈時手腳變快，3 秒內才來得及打好幾下。
const CHARM_PACE := 1.9
const KIN_RANGE := 280.0
## 身邊多近有叛徒，就先打叛徒。
const TRAITOR_RANGE := 120.0
const CHARMED := &"td_charmed"
const LOVE_EDGE := Vector3(1.0, 0.16, 0.55)

var move_speed := 82.0
var damage := 8.0
var attack_range := 40.0
var strike_reach := 54.0
var strike_half_angle := deg_to_rad(42.0)
var windup_time := 0.55
var strike_time := 0.12
var recover_time := 0.8
var stagger_time := 0.45
var tall := 36.0
## 倒下後多久消失。
var death_time := 0.62
var kind := Kind.SHADE
## 衝撞的速度，零代表原地揮擊。
var charge_speed := 0.0
## 衝撞預告的長度，前面有東西擋住就會變短。
var lane_length := 0.0
var is_guard: bool:
	get:
		return kind == Kind.GUARD

## 擋在體力前面的護盾。有護盾時不會被疊恐慌和著迷。
var shield := 0.0
var shield_full := 0.0

var state := State.SLEEP
var state_time := 0.0

## 這一下已經打過誰。
var _struck: Array[TdActor] = []
var _clock := 0.0
var _walk_phase := 0.0
var _bar := TdBar.new()
var _warning := TdWarning.new()
## 剛被打斷過，這段時間不會再被打斷，才有機會還手。
var _steady_left := 0.0
## 恐慌的每一層：x 是每秒傷害，y 是剩幾秒。
var _panic: Array[Vector2] = []
var _panic_total := 0.0
var _panic_clock := 0.0
var _stain_left := 0.0
var _charm := 0.0
var _charm_limit := Damage.CHARM_FULL
var _charm_left := 0.0
var _is_waiting := false
var _bubble: TdBubble


func _ready() -> void:
	add_to_group("td_enemies")
	health = max_health
	_clock = randf() * 3.0
	_bar.z_index = 2
	add_child(_bar)
	add_child(_warning)


## 出口的守門人：更大、更慢、打得更痛。
func make_guard() -> void:
	kind = Kind.GUARD
	max_health = 420.0
	radius = 16.0
	move_speed = 62.0
	damage = 20.0
	attack_range = 66.0
	strike_reach = 96.0
	strike_half_angle = deg_to_rad(60.0)
	windup_time = 0.8
	tall = 64.0


## 衝撞的長角獸：預告一條直線，然後撞過來。撞空時停很久，是反擊的機會。
func make_beast() -> void:
	kind = Kind.BEAST
	max_health = 110.0
	radius = 11.0
	move_speed = 64.0
	damage = 14.0
	attack_range = 132.0
	charge_speed = 350.0
	strike_reach = 160.0
	windup_time = 0.75
	strike_time = 0.45
	recover_time = 1.3
	tall = 24.0


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	state_time += delta * _pace()
	_tick_charm(delta)
	_steady_left = maxf(_steady_left - delta, 0.0)
	if is_alive():
		_tick_panic(delta)
	_tick_body(delta)
	var player := get_tree().get_first_node_in_group("td_player") as TdPlayer
	if player != null:
		_think(delta, player)
	_animate()
	_bar.queue_redraw()
	_warning.queue_redraw()
	queue_redraw()


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if is_guard:
		hit.knockback *= 0.25
	_soak(hit)
	if hit.panic > 0 and is_alive():
		add_panic(hit.panic, hit.amount)
	if not super.receive(hit, direction):
		return false
	if not is_alive():
		_enter(State.DEAD)
	elif hit.staggers and _can_be_staggered():
		_steady_left = stagger_time + (GUARD_STEADY if is_guard else STEADY)
		_enter(State.STAGGER)
	elif state == State.SLEEP:
		_enter(State.APPROACH)
	add_charm(hit.charm)
	return true


func give_shield(amount: float) -> void:
	if not is_alive():
		return
	shield = maxf(shield, amount)
	shield_full = shield
	if _bubble == null:
		_bubble = TdBubble.new()
		add_child(_bubble)


func drop_shield() -> void:
	if shield > 0.0:
		shield = 0.0
		shield_broken.emit()


## 護盾先扛，扛不完的才扣體力。
func _soak(hit: HitInfo) -> void:
	if shield <= 0.0:
		return
	hit.blocked = minf(shield, hit.amount)
	hit.amount -= hit.blocked
	hit.panic = 0
	hit.charm = 0.0
	shield -= hit.blocked
	if shield <= 0.001:
		shield = 0.0
		shield_broken.emit()


## 疊恐慌。amount 是造成這幾層的那次傷害。滿了就換掉最弱的一層。
func add_panic(stacks: int, amount: float) -> void:
	if shield > 0.0:
		return
	for index: int in stacks:
		var layer := Vector2(amount * Damage.PANIC_RATE, Damage.PANIC_TIME)
		if _panic.size() < Damage.PANIC_MAX:
			_panic.append(layer)
			continue
		var weakest := 0
		for other: int in _panic.size():
			if _panic[other].x * _panic[other].y < _panic[weakest].x * _panic[weakest].y:
				weakest = other
		if layer.x * layer.y > _panic[weakest].x * _panic[weakest].y:
			_panic[weakest] = layer


func panic_count() -> int:
	return _panic.size()


## 每層傷害，傳給別人時用。
func panic_layers() -> Array[Vector2]:
	return _panic.duplicate()


## 接收別人傳來的恐慌，並且也沾上黑影，可以一路傳下去。
## 只補到對方的層數、留下強的，不會越傳越多層。
func catch_panic(layers: Array[Vector2]) -> void:
	if state == State.SLEEP:
		_enter(State.APPROACH)
	if shield > 0.0:
		return
	var most := maxi(_panic.size(), layers.size())
	for layer: Vector2 in layers:
		_panic.append(Vector2(layer.x, Damage.PANIC_TIME))
	_panic.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x * a.y > b.x * b.y)
	_panic.resize(most)
	stain(Damage.PANIC_TIME)


func stain(seconds: float) -> void:
	_stain_left = maxf(_stain_left, seconds)


func is_stained() -> bool:
	return _stain_left > 0.0


## 持續傷害：不擊退、不閃白，也不會打斷動作。
func hurt_quietly(amount: float) -> void:
	if not is_alive():
		return
	if shield > 0.0:
		var tick_hit := HitInfo.new()
		tick_hit.amount = amount
		_soak(tick_hit)
		amount = tick_hit.amount
	health = maxf(health - amount, 0.0)
	_panic_total += amount
	if state == State.SLEEP:
		_enter(State.APPROACH)
	if not is_alive():
		_report_panic()
		_enter(State.DEAD)
		defeated.emit()


func _tick_panic(delta: float) -> void:
	_stain_left = maxf(_stain_left - delta, 0.0)
	var amount := 0.0
	for index: int in range(_panic.size() - 1, -1, -1):
		var layer := _panic[index]
		amount += layer.x * minf(delta, layer.y)
		layer.y -= delta
		if layer.y <= 0.0:
			_panic.remove_at(index)
		else:
			_panic[index] = layer
	if amount > 0.0:
		hurt_quietly(amount)
	_panic_clock += delta
	if _panic_clock >= 0.5:
		_panic_clock = 0.0
		_report_panic()


func _report_panic() -> void:
	if _panic_total >= 0.5:
		panic_hurt.emit(_panic_total)
		_panic_total = 0.0


## 累積著迷，滿了就倒戈。已經倒戈的時候不再累積。
func add_charm(amount: float) -> void:
	if amount <= 0.0 or not is_alive() or is_charmed() or state == State.SWOON:
		return
	_charm += amount
	if _charm < _charm_limit:
		return
	_charm = 0.0
	_charm_limit += Damage.CHARM_STEP
	_struck.clear()
	if is_guard:
		_enter(State.SWOON)
	else:
		_charm_left = Damage.CHARM_TIME
		add_to_group(CHARMED)
		_enter(State.APPROACH)
	charm_started.emit()


func is_charmed() -> bool:
	return _charm_left > 0.0 and is_alive()


## 頭上要不要有愛心：倒戈中，或守門的正在恍神。
func is_in_love() -> bool:
	return is_charmed() or state == State.SWOON


## 給畫面用：累積了幾成；倒戈時是剩下幾成時間。
func charm_ratio() -> float:
	if state == State.SWOON:
		return 1.0 - state_time / Damage.SWOON_TIME
	if is_charmed():
		return _charm_left / Damage.CHARM_TIME
	return _charm / _charm_limit


func _tick_charm(delta: float) -> void:
	if _charm_left <= 0.0:
		return
	_charm_left -= delta
	if _charm_left > 0.0 and is_alive():
		return
	_charm_left = 0.0
	remove_from_group(CHARMED)
	charm_ended.emit()
	if is_alive():
		# 回過神來會愣一下。
		_enter(State.STAGGER)


func _pace() -> float:
	if is_charmed() and state in [State.WINDUP, State.RECOVER]:
		return CHARM_PACE
	return 1.0


## 守門的出手時不會被打斷。
func _can_be_staggered() -> bool:
	if state == State.SWOON:
		return false
	if is_guard and state in [State.WINDUP, State.STRIKE]:
		return false
	return _steady_left <= 0.0


func _enter(next: State) -> void:
	state = next
	state_time = 0.0


## 現在要打誰。倒戈的打同伴；沒倒戈的如果身邊有叛徒，先打叛徒。
func _pick_target(player: TdPlayer) -> TdActor:
	if is_charmed():
		return _nearest_kin(&"td_enemies", KIN_RANGE, player)
	if not get_tree().get_nodes_in_group(CHARMED).is_empty():
		var traitor := _nearest_kin(CHARMED, TRAITOR_RANGE, player)
		if traitor != null:
			return traitor
	return player


func _nearest_kin(group: StringName, reach: float, player: TdPlayer) -> TdEnemy:
	var best: TdEnemy = null
	var best_gap := reach
	for node: Node in get_tree().get_nodes_in_group(group):
		var other := node as TdEnemy
		if other == null or other == self or not other.is_alive():
			continue
		if other.is_charmed() == is_charmed():
			continue
		# 不去吵醒主角還沒遇到的敵人。
		if other.state == State.SLEEP and other.ground.distance_to(player.ground) > WAKE_RANGE:
			continue
		var gap := other.ground.distance_to(ground)
		if gap < best_gap and _can_get_to(other):
			best = other
			best_gap = gap
	return best


## 找路用的地圖只通往主角，所以只挑直線走得到、或已經打得到的同伴。
func _can_get_to(other: TdEnemy) -> bool:
	if _has_wide_line(other.ground):
		return true
	var is_close := other.ground.distance_to(ground) <= attack_range and charge_speed <= 0.0
	return is_close and map.has_sight(ground, other.ground)


func _think(delta: float, player: TdPlayer) -> void:
	var offset := player.ground - ground
	match state:
		State.SLEEP:
			var near := offset.length() < WAKE_RANGE
			if near and player.is_alive() and map.has_sight(ground, player.ground):
				_enter(State.APPROACH)
		State.APPROACH:
			var target := _pick_target(player)
			_is_waiting = false
			if target != null:
				_approach(delta, target)
			else:
				_follow(delta, player)
		State.WINDUP:
			if state_time >= windup_time:
				_enter(State.STRIKE)
				if charge_speed > 0.0:
					charged.emit()
				_try_strike(player)
		State.STRIKE:
			if charge_speed > 0.0:
				_charge(delta)
			_try_strike(player)
			if state_time >= strike_time:
				_enter(State.RECOVER)
		State.RECOVER:
			if state_time >= recover_time:
				_enter(State.APPROACH)
		State.STAGGER:
			if state_time >= stagger_time:
				_enter(State.APPROACH)
		State.SWOON:
			_swoon(delta, player)
		State.DEAD:
			if state_time > death_time:
				queue_free()


## 往前衝。撞到東西就停下來。
func _charge(delta: float) -> void:
	var before := ground
	shift(aim * charge_speed * delta)
	# 擦到牆會沿著牆滑，偏離預告的方向就算撞到。
	var gained := (ground - before).dot(aim)
	if gained < charge_speed * delta * 0.8 or absf((ground - before).cross(aim)) > 0.5:
		_enter(State.RECOVER)


## 守門的恍神：停手，中途往自己身上打一下。
func _swoon(delta: float, player: TdPlayer) -> void:
	var middle := Damage.SWOON_TIME * 0.5
	if state_time >= middle and state_time - delta < middle:
		var hit := HitInfo.new()
		hit.amount = Damage.base_amount(player.tuning.weapon_damage, Damage.SWOON_POWER)
		receive(hit, -aim)
		struck_kin.emit(self, hit, -aim)
	if state == State.SWOON and state_time >= Damage.SWOON_TIME:
		charm_ended.emit()
		_enter(State.APPROACH)


## 倒戈了但附近沒有同伴可打，就跟在主角旁邊。
func _follow(delta: float, player: TdPlayer) -> void:
	var offset := player.ground - ground
	_is_waiting = offset.length() < 52.0
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	if _is_waiting:
		return
	var heading := aim if _has_wide_line(player.ground) else map.path_direction(ground)
	var step := heading * move_speed * 1.3 * delta
	_walk_phase += step.length() / 34.0
	shift(step)


func _approach(delta: float, target: TdActor) -> void:
	if not target.is_alive():
		return
	var offset := target.ground - ground
	var direct := map.has_sight(ground, target.ground)
	var clear := _has_wide_line(target.ground)
	var heading := offset.normalized()
	if not clear and target is TdPlayer:
		heading = map.path_direction(ground)
	if heading != Vector2.ZERO:
		aim = heading
	var can_strike := clear if charge_speed > 0.0 else direct
	if can_strike and offset.length() <= attack_range:
		if offset != Vector2.ZERO:
			aim = offset.normalized()
		_struck.clear()
		if charge_speed > 0.0:
			lane_length = _open_lane()
		_enter(State.WINDUP)
		return
	var push := Vector2.ZERO
	for node: Node in get_tree().get_nodes_in_group("td_enemies"):
		var other := node as TdEnemy
		if other == null or other == self or not other.is_alive():
			continue
		var away := ground - other.ground
		var room := radius + other.radius + (2.0 if other == target else 8.0)
		if away.length() < room and away != Vector2.ZERO:
			push += away.normalized() * (1.0 - away.length() / room)
	var haste := 1.5 if is_charmed() else 1.0
	var step := (heading + push * 1.6).limit_length(1.0) * move_speed * haste * delta
	_walk_phase += step.length() / 34.0
	shift(step)


## 往前衝會停在哪裡。
func _open_lane() -> float:
	var length := 0.0
	while length < strike_reach:
		if not map.fits(ground + aim * (length + 8.0), wall_radius()):
			break
		length += 8.0
	return maxf(length, 16.0)


## 身體兩側也都沒被擋住，才直線走過去，避免卡在牆角。
func _has_wide_line(target: Vector2) -> bool:
	var side := (target - ground).orthogonal().normalized() * wall_radius()
	if not map.has_line(ground, target):
		return false
	return map.has_line(ground + side, target + side) and map.has_line(ground - side, target - side)


## 倒戈的只打同伴；沒倒戈的會打到主角，也會打到範圍裡的叛徒。
func _try_strike(player: TdPlayer) -> void:
	var victims: Array[TdActor] = []
	if not is_charmed():
		victims.append(player)
	for node: Node in get_tree().get_nodes_in_group(&"td_enemies" if is_charmed() else CHARMED):
		var other := node as TdEnemy
		if other != null and other != self and other.is_charmed() != is_charmed():
			victims.append(other)
	for victim: TdActor in victims:
		if victim in _struck or not victim.is_alive() or not _reaches(victim):
			continue
		_struck.append(victim)
		_strike(victim, player)


func _reaches(victim: TdActor) -> bool:
	if charge_speed > 0.0:
		if ground.distance_to(victim.ground) > radius + victim.radius + 7.0:
			return false
	elif not in_sector(victim, strike_reach, strike_half_angle):
		return false
	return map.has_sight(ground, victim.ground)


func _strike(victim: TdActor, player: TdPlayer) -> void:
	var hit := HitInfo.new()
	hit.knockback = 140.0
	if victim == player:
		hit.amount = damage
		if player.receive(hit, aim):
			Feel.freeze(0.05)
			Feel.shake(3.0)
		return
	# 叛徒打同伴很痛，還會讓對方愣住；同伴圍毆叛徒只有平常的力道，他才撐得久。
	hit.amount = damage
	if is_charmed():
		hit.amount = Damage.base_amount(player.tuning.weapon_damage, Damage.TRAITOR_POWER)
		hit.staggers = true
	if victim.receive(hit, aim):
		struck_kin.emit(victim as TdEnemy, hit, aim)


# --- 畫面 -----------------------------------------------------------------


func _draw() -> void:
	if state == State.DEAD:
		return
	_draw_shadow()


## 地上要不要畫出攻擊範圍。
func is_warning() -> bool:
	return state == State.WINDUP or (state == State.STRIKE and charge_speed <= 0.0)


func warning_progress() -> float:
	return 1.0 if state == State.STRIKE else clampf(state_time / windup_time, 0.0, 1.0)


func _animate() -> void:
	if sheet == null:
		return
	match state:
		State.APPROACH:
			if _is_waiting:
				show_frame("idle", _clock * 0.6)
			else:
				show_frame("walk", _walk_phase)
		State.SWOON:
			show_frame("stagger", 0.5 + 0.4 * sin(state_time * 9.0))
		State.WINDUP:
			show_frame("windup", state_time / windup_time)
		State.STRIKE:
			var pace := state_time * 3.0 if charge_speed > 0.0 else state_time / strike_time
			show_frame("strike", pace)
		State.STAGGER, State.DEAD:
			show_frame("stagger", state_time / stagger_time)
		_:
			show_frame("idle", _clock * 0.6)
	set_effect(&"white", 0.8 if _flash_left > 0.0 and is_alive() else 0.0)
	var dread := clampf(_panic.size() / 8.0, 0.0, 1.0)
	set_effect(&"dread", maxf(dread, 0.35 if is_stained() else 0.0))
	set_effect(&"blush", 1.0 if is_in_love() else charm_ratio() * 0.6)
	set_effect_color(&"outline_light", LOVE_EDGE if is_in_love() else Vector3.ZERO)
	if state == State.DEAD:
		set_effect(&"dissolve", clampf(state_time / 0.6, 0.0, 1.0))
