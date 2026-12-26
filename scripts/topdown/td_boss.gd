class_name TdBoss
extends TdEnemy
## 王「只剩鞋印的東西」。平常身體半透明，出手時才整個現形。
## 每 12 秒會踩到自己散掉的鞋帶跌倒，那是破綻。

signal move_changed(move: Move)
signal stepped(at: Vector2, heading: Vector2, is_left: bool)
signal enraged
## 剩最後一點血，停下來了。
signal stopped
signal hazard_placed(hazard: TdHazard, during: Move)
signal hazard_burst(hazard: TdHazard, during: Move)

## 第一行是共同的，後面依序是「來退貨的人」「認不得的人」「念名單的人」「昨天的自己」
## 「包花的手」「已經發生的事」「地面」「以為還很遠」「響個不停的電話」自己的。
enum Move {
	STALK, STOMP, SWEEP, CHASE, CROWD, TRIP,
	VISIT, THROW, DOORS, WALL,
	SPLIT, NOTES, UMBRELLA,
	READ, WHIP, STARE, PAIR,
	ECHO, BUS, BELL, TWICE,
	CLAP, SNIP, RIBBON, PETALS,
	DRAW, TOPPLE, SAME,
	HEAVE, CRACK, RISE,
	FAR, BEAM, BRAKE, BOTH,
	RINGS, CORD, EIGHTH,
}

const TRIP_TIME := 0.5
const RISE_TIME := 0.45
const RECOVER_TIME := 0.55
## 連續踩踏時，每腳之間停一下，後面幾腳的預告再快也不低於這麼久。
const STOMP_PAUSE := 0.16
const STOMP_LEAST := 0.6
const LANE_HALF := 24.0
const CHASE_LEAST := 0.55
## 一招連續幾次沒被挑到，下次就優先出。
const FORGOTTEN := 3
const CHASE_REACH := 330.0
## 藏起來時鞋子鑲一圈暗紅，才找得到牠在哪。
const HIDDEN_EDGE := Vector3(0.75, 0.06, 0.1)
const WEAK_EDGE := Vector3(1.0, 0.55, 0.12)

var data: BossData
var move := Move.STALK
var move_time := 0.0
## 半血後變快，多一招。
var is_enraged := false
## 停下來之後什麼都打不到牠，牠也不再出招。由 TdVerdict 決定接下來怎樣。
var has_stopped := false
## 停下來時的樣子：手放下幾成、縮起來幾成、口袋多亮。
var grip := 0.0
var cower := 0.0
var pocket := 0.0
## 掉在地上的東西往哪一邊放，才不會蓋住客人。
var litter := -1.0

var _weak_clock := 0.0
var _count := 0
var _last := Move.TRIP
var _skipped: Dictionary[int, int] = {}
var _stalk_for := 1.4
var _hazards: Array[TdHazard] = []
var _run_left := 0.0
var _has_hit := false
var _pause := 0.0
var _hidden := 0.0
var _stride := 0.0
var _is_left := false
var _from := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func make_boss(from_data: BossData) -> void:
	data = from_data
	kind = Kind.GUARD
	max_health = data.max_health
	radius = 20.0
	move_speed = data.move_speed
	tall = 112.0
	death_time = 2.2
	_bar.visible = false
	_rng.randomize()


## 鏡頭要往哪裡靠。
func camera_spot() -> Vector2:
	return position


## 放上這隻王自己的東西，例如場上的門。
func furnish(_host: TdRoom) -> void:
	pass


## 王身上發出來的光。破綻時領口透出光。
func lamps() -> Array[DreamLamp]:
	var found: Array[DreamLamp] = []
	if is_weak():
		found.append(DreamLamp.create(
			ground + aim * 40.0, 34.0, 210.0, Color(1.0, 0.7, 0.32), 3.0
		))
	if has_stopped and pocket > 0.0:
		found.append(DreamLamp.create(ground + aim * 26.0, 30.0, 120.0, TdVerdict.PHONE, 2.0 * pocket))
	return found


## 正沿著紅線衝過來。
func is_rushing() -> bool:
	return _run_left > 0.0


func is_weak() -> bool:
	if not is_alive() or move != Move.TRIP:
		return false
	return move_time >= TRIP_TIME and move_time < TRIP_TIME + data.weak_time


## 破綻倒數，1 是剛站起來，0 是下一刻就會跌倒。
func weak_ratio() -> float:
	return clampf(1.0 - _weak_clock / data.weak_every, 0.0, 1.0)


func receive(hit: HitInfo, direction: Vector2) -> bool:
	if has_stopped:
		return false
	if has_foresight and hit.amount > 0.0:
		return super.receive(hit, Vector2.ZERO)
	hit.knockback = 0.0
	# 恐慌照原本的傷害算，破綻的加成在每次扣血時才乘，不會乘兩次。
	var stacks := hit.panic
	var plain := hit.amount
	hit.panic = 0
	var fear := hit.fear
	hit.fear = 0.0
	if is_weak():
		hit.amount *= data.weak_power
	var was_alive := is_alive()
	var landed := super.receive(hit, direction)
	hit.fear = fear
	if is_alive():
		_scare(hit, stacks, plain)
	_after_hurt(was_alive)
	return landed


## 跌倒時著迷只會累積到差一點，站起來後再觸發，才不會浪費破綻。
func add_charm(amount: float, extra: float = 0.0) -> void:
	if _calm_left > 0.0:
		return
	if move == Move.TRIP and state == State.APPROACH:
		_charm = minf(_charm + amount, _charm_limit - 1.0)
		return
	super.add_charm(amount, extra)


func hurt_quietly(amount: float) -> void:
	if has_stopped:
		return
	var was_alive := is_alive()
	super.hurt_quietly(amount * (data.weak_power if is_weak() else 1.0))
	_after_hurt(was_alive)


func _after_hurt(was_alive: bool) -> void:
	if not is_alive():
		if was_alive:
			_clear_hazards()
		return
	if least_health > 0.0 and health <= least_health:
		_stop()
		return
	if not is_enraged and health <= max_health * 0.5:
		is_enraged = true
		enraged.emit()


## 停下來：場上的招式收掉，身上的恐慌、著迷和引信也都不算了。
func _stop() -> void:
	has_stopped = true
	_panic.clear()
	_charm = 0.0
	fuse = null
	hunter = null
	# 不在這一組，瞄準、技能和觸發就都不會再找上牠。
	remove_from_group("td_enemies")
	_clear_hazards()
	_enter(State.APPROACH)
	_begin(Move.STALK)
	stopped.emit()


## 停下來之後才真的打倒。
func fall() -> void:
	has_stopped = false
	health = 0.0
	_enter(State.DEAD)
	defeated.emit()


func _can_be_staggered() -> bool:
	return false


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.SWOON or next == State.DEAD:
		_clear_hazards()
		_begin(Move.STALK)


func is_warning() -> bool:
	return false


func _haste() -> float:
	return 1.2 if is_enraged else 1.0


func _think(delta: float, player: TdPlayer) -> void:
	if has_stopped:
		# 一直面對著他，擋在前面。放下手之後就不擋了。
		var offset := player.ground - ground
		if offset != Vector2.ZERO and grip < 1.0:
			aim = aim.slerp(offset.normalized(), 1.0 - exp(-5.0 * delta)).normalized()
		return
	if state != State.APPROACH:
		super._think(delta, player)
		return
	move_time += delta
	if move != Move.TRIP:
		_weak_clock += delta
	if not player.is_alive():
		_clear_hazards()
		_begin(Move.STALK)
		return
	_act(delta, player)


func _act(delta: float, player: TdPlayer) -> void:
	match move:
		Move.STALK:
			_stalk(delta, player)
		Move.STOMP:
			_stomp(delta, player)
		Move.SWEEP:
			_sweep()
		Move.CHASE:
			_chase(delta, player)
		Move.CROWD:
			_crowd(player)
		Move.TRIP:
			if move_time >= TRIP_TIME + data.weak_time + RISE_TIME:
				_weak_clock = 0.0
				_begin(Move.STALK)


func _begin(next: Move) -> void:
	move = next
	move_time = 0.0
	_count = 0
	_pause = 0.0
	_run_left = 0.0
	_has_hit = false
	if next == Move.STALK:
		_stalk_for = _rng.randf_range(0.9, 1.6) / _haste()
	move_changed.emit(next)


## 慢慢繞到主角旁邊，然後挑下一招。
func _stalk(delta: float, player: TdPlayer) -> void:
	var offset := player.ground - ground
	if offset != Vector2.ZERO:
		aim = aim.slerp(offset.normalized(), 1.0 - exp(-7.0 * delta)).normalized()
	if offset.length() > 74.0:
		_walk(aim * move_speed * _haste() * delta)
	if move_time < _stalk_for:
		return
	if _weak_clock >= data.weak_every:
		_stumble()
		return
	var next := _choose(offset.length())
	_last = next
	_begin(next)


## 該露出破綻了。
func _stumble() -> void:
	_begin(Move.TRIP)


## 平常會用的招，和半血後才有的那一招。
func _all_moves() -> Array[Move]:
	return [Move.STOMP, Move.SWEEP, Move.CHASE]


func _rage_move() -> Move:
	return Move.CROWD


## 依距離放進幾張籤，越多張越常用。
func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.STOMP, Move.STOMP]
	if gap < data.sweep_reach:
		bag.append_array([Move.SWEEP, Move.SWEEP, Move.SWEEP])
	bag.append_array([Move.CHASE, Move.CHASE])
	if gap > 110.0:
		bag.append(Move.CHASE)
	if is_enraged:
		bag.append_array([Move.CROWD, Move.CROWD])
	return bag


## 不連續用同一招。
func _choose(gap: float) -> Move:
	var rage := _rage_move()
	var allowed := _options(gap).filter(func(option: Move) -> bool: return option != _last)
	var picked: Move = allowed[_rng.randi() % allowed.size()]
	# 太久沒出的招優先，每一場才看得到全部招式。
	for option: Move in allowed:
		if _skipped.get(option, FORGOTTEN if option == rage else 0) >= FORGOTTEN:
			picked = option
	for option: Move in _all_moves():
		_skipped[option] = _skipped.get(option, 0) + 1
	if is_enraged:
		_skipped[rage] = _skipped.get(rage, 0) + 1
	_skipped[picked] = 0
	return picked


## 連續三腳，每一腳都跟著主角，踩下前停住。
func _stomp(delta: float, player: TdPlayer) -> void:
	if _hazards.is_empty():
		if _count >= data.stomp_count:
			if move_time >= RECOVER_TIME:
				_begin(Move.STALK)
			return
		if _count > 0 and move_time < STOMP_PAUSE:
			return
		var step := _hazard(TdHazard.Shape.CIRCLE, player.ground, data.stomp_radius, data.stomp_damage)
		step.windup = data.stomp_windup / _haste()
		if _count > 0:
			step.windup = maxf(step.windup * 0.68, STOMP_LEAST)
		step.follow = player
		_from = ground
		_count += 1
		move_time = 0.0
		return
	# 身體跟著腳過去，踩下去的那一刻剛好到。
	var target := _hazards[0].ground
	var part := clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0)
	var toward := target - ground
	if toward.length() > 8.0:
		aim = aim.slerp(toward.normalized(), 1.0 - exp(-9.0 * delta)).normalized()
	var spot := target - aim * 24.0
	_go(_from.lerp(spot, smoothstep(0.1, 0.95, part)))


func _sweep() -> void:
	if _count == 0:
		_count = 1
		var fan := _hazard(TdHazard.Shape.SECTOR, ground, data.sweep_reach, data.sweep_damage)
		fan.aim = aim
		fan.half_angle = deg_to_rad(data.sweep_half_angle)
		fan.windup = data.sweep_windup / _haste()
		fan.knockback = data.sweep_push
		move_time = 0.0
	elif _hazards.is_empty() and move_time >= data.sweep_windup / _haste() + RECOVER_TIME:
		_begin(Move.STALK)


## 身體變淡，沿著一條線衝過主角，再回頭。
func _chase(delta: float, player: TdPlayer) -> void:
	if _run_left > 0.0:
		_run(delta, player)
		return
	if not _hazards.is_empty():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if _count >= data.chase_count + (1 if is_enraged else 0):
		if move_time >= RECOVER_TIME:
			_begin(Move.STALK)
		return
	_count += 1
	var offset := player.ground - ground
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	var lane := _hazard(TdHazard.Shape.LANE, ground, _clear_run(ground, aim), data.chase_damage)
	lane.aim = aim
	lane.half_width = LANE_HALF
	lane.windup = data.chase_windup * (1.0 if _count == 1 else 0.8) / _haste()
	lane.windup = maxf(lane.windup, CHASE_LEAST)
	lane.hits = false
	lane.burst.connect(func(done: TdHazard) -> void: _run_left = done.reach)


func _run(delta: float, player: TdPlayer) -> void:
	if not _has_hit and _runs_over(player):
		_has_hit = true
		var hit := HitInfo.new()
		hit.amount = data.chase_damage
		hit.knockback = 240.0
		if player.receive(hit, aim):
			Feel.freeze(0.06)
			Feel.shake(5.0)
	var step := minf(data.chase_speed * _haste() * delta, _run_left)
	var before := ground
	_walk(aim * step)
	_run_left -= step
	if ground.distance_to(before) < step * 0.5:
		_run_left = 0.0
	if _run_left <= 0.0:
		_has_hit = false
		_pause = 0.28
		move_time = 0.0
		_on_run_end()


func _on_run_end() -> void:
	pass


## 只有紅線裡、在前面的人會被撞到。
func _runs_over(player: TdPlayer) -> bool:
	var offset := player.ground - ground
	var along := offset.dot(aim)
	if along < 0.0 or along > minf(LANE_HALF, _run_left) + player.radius:
		return false
	return absf(offset.cross(aim)) <= LANE_HALF + player.radius * 0.6


## 往前跑到哪裡會撞到東西。至少衝過主角一段。
func _clear_run(from: Vector2, way: Vector2) -> float:
	var length := 40.0
	while length < CHASE_REACH and map.fits(from + way * (length + 10.0), wall_radius()):
		length += 10.0
	return length


## 半血後：身體變淡，腳步從四面八方踩下來。
func _crowd(player: TdPlayer) -> void:
	var beat := 0.62 / _haste()
	if _count < data.crowd_waves:
		if move_time >= _count * beat:
			_count += 1
			_drop_steps(player)
	elif _hazards.is_empty() and move_time >= _count * beat + data.crowd_windup + 0.4:
		_begin(Move.STALK)


## 一腳對準主角，其他落在周圍。彼此隔開，一定有縫可以走。
func _drop_steps(player: TdPlayer) -> void:
	var spots: Array[Vector2] = [player.ground]
	for attempt: int in 40:
		if spots.size() >= 6:
			break
		var way := Vector2.from_angle(_rng.randf() * TAU)
		var spot := player.ground + way * _rng.randf_range(90.0, 230.0)
		var is_free := map.fits(spot, 8.0)
		for other: Vector2 in spots:
			is_free = is_free and other.distance_to(spot) > data.crowd_radius * 2.0 + 26.0
		if is_free:
			spots.append(spot)
	for spot: Vector2 in spots:
		var step := _hazard(TdHazard.Shape.CIRCLE, spot, data.crowd_radius, data.crowd_damage)
		step.windup = data.crowd_windup
		step.aim = Vector2.from_angle(_rng.randf() * TAU)
		hazard_placed.emit(step, move)


func _hazard(shape: TdHazard.Shape, at: Vector2, reach: float, power: float) -> TdHazard:
	var hazard := TdHazard.new()
	hazard.shape = shape
	hazard.ground = at
	hazard.reach = reach
	hazard.damage = power
	hazard.aim = aim
	hazard.position = TdMap.to_screen(at).round()
	hazard.burst.connect(_on_hazard_burst)
	_hazards.append(hazard)
	get_parent().add_child(hazard)
	return hazard


func _on_hazard_burst(hazard: TdHazard) -> void:
	_hazards.erase(hazard)
	if move == Move.STOMP:
		# 從踩到地面開始算收招，這段是反擊的機會。
		move_time = 0.0
	hazard_burst.emit(hazard, move)


func _clear_hazards() -> void:
	for hazard: TdHazard in _hazards:
		if is_instance_valid(hazard):
			hazard.cancel()
	_hazards.clear()


func _walk(motion: Vector2) -> void:
	var before := ground
	shift(motion)
	var moved := ground.distance_to(before)
	_walk_phase += moved / (124.0 if is_rushing() else 92.0)
	_stride += moved
	if _stride >= (62.0 if is_rushing() else 46.0):
		_stride = 0.0
		_is_left = not _is_left
		stepped.emit(ground, aim, _is_left)


func _go(spot: Vector2) -> void:
	shift(spot - ground)


# --- 畫面 -----------------------------------------------------------------


## 看得見的時候才算，正在隱身就不算。
func is_shown() -> bool:
	return _hidden <= 0.0


func _animate() -> void:
	if sheet == null:
		return
	var is_hidden := move == Move.STALK or move == Move.CHASE or move == Move.CROWD
	is_hidden = is_hidden and state == State.APPROACH and not has_stopped
	_hidden = move_toward(_hidden, 1.0 if is_hidden else 0.0, get_physics_process_delta_time() * 5.0)
	match state:
		State.SLEEP:
			show_frame("idle", _clock * 0.5)
		State.SWOON:
			show_frame("down", _clock * 0.8)
		State.DEAD:
			show_frame("trip", minf(state_time * 1.4, 1.0))
		_:
			_animate_move()
	set_effect(&"white", 0.55 if _flash_left > 0.0 and is_alive() else 0.0)
	set_effect(&"dread", clampf(panic_count() / 20.0, 0.0, 0.5))
	set_effect(&"blush", 1.0 if is_in_love() else charm_ratio() * 0.6)
	set_effect(&"vanish", _hidden * data.fade)
	# 不會變淡的王看得清楚，不用再鑲邊。
	var edge := HIDDEN_EDGE * _hidden * signf(data.fade)
	if is_in_love():
		edge = LOVE_EDGE
	elif is_weak():
		edge = WEAK_EDGE
	set_effect_color(&"outline_light", edge)
	set_effect(&"dissolve", clampf((state_time - 0.5) / 1.6, 0.0, 1.0) if state == State.DEAD else 0.0)


func _animate_move() -> void:
	if has_stopped:
		if cower > 0.0:
			show_frame("cower", cower)
		else:
			show_frame("bar", grip)
		return
	match move:
		Move.STOMP:
			var part := 1.0
			if not _hazards.is_empty():
				part = clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0) * 0.6
			elif _count > 0:
				part = 0.64 + clampf(move_time / RECOVER_TIME, 0.0, 1.0) * 0.36
			show_frame("stomp", part)
		Move.SWEEP:
			var windup := data.sweep_windup / _haste()
			var part := move_time / windup * 0.44
			if move_time > windup:
				part = 0.55 + (move_time - windup) / RECOVER_TIME * 0.45
			show_frame("sweep", part)
		Move.CHASE:
			if _run_left > 0.0:
				show_frame("run", _walk_phase)
			else:
				show_frame("idle", _clock)
		Move.TRIP:
			if move_time < TRIP_TIME:
				show_frame("trip", move_time / TRIP_TIME)
			elif move_time < TRIP_TIME + data.weak_time:
				show_frame("down", _clock * 0.8)
			else:
				show_frame("trip", 1.0 - (move_time - TRIP_TIME - data.weak_time) / RISE_TIME)
		_:
			show_frame("walk", _walk_phase)
