class_name TdBossLights
extends TdBossSong
## 前任掌櫃的王「以為還很遠」：只有兩盞車燈的車頭。燈在路的那一頭，忽然就到了面前。

const TRACK := 30.0
const FADE := 5.0

var _is_far := false


func _songs() -> Dictionary[Move, Callable]:
	return {Move.BEAM: _beam, Move.BRAKE: _brake}


func _dances() -> Dictionary[Move, String]:
	return {Move.BEAM: "sweep", Move.BRAKE: "stomp"}


func _all_moves() -> Array[Move]:
	return [Move.FAR, Move.BEAM, Move.BRAKE]


func _rage_move() -> Move:
	return Move.BOTH


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.FAR, Move.FAR, Move.BEAM, Move.BRAKE, Move.BRAKE]
	if gap > 110.0:
		bag.append(Move.FAR)
	if is_enraged:
		bag.append_array([Move.BOTH, Move.BOTH])
	return bag


func _act(delta: float, player: TdPlayer) -> void:
	if move in [Move.FAR, Move.BOTH]:
		_come_from_far(delta, player)
	else:
		super._act(delta, player)


## 遠光燈照過來，再跟著人轉一次。
func _beam(player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	for index: int in 3 if is_enraged else 2:
		beats.append(Beat.create(_soon(num(&"beam_every")) * index, func() -> void:
			_face(player.ground)
			var cone := _hazard(
				TdHazard.Shape.SECTOR, ground, num(&"beam_reach"), num(&"beam_harm")
			)
			cone.aim = aim
			cone.half_angle = deg_to_rad(num(&"beam_half"))
			cone.windup = _soon(num(&"beam_wait"))))
	return beats


## 兩條煞車痕，中間站得下一個人；接著壓在中間。
func _brake(_player: TdPlayer) -> Array[Beat]:
	var tracks := func() -> void:
		for side: float in [-TRACK, TRACK]:
			_lane("brake", ground + aim.orthogonal() * side, aim)
	var middle := func() -> void: _lane("brake", ground, aim, TRACK - num(&"brake_half"))
	return [Beat.create(0.0, tracks), Beat.create(_soon(num(&"brake_every")), middle)]


## 退到路的那一頭，沿著紅線衝過來。半血後同時還有另一對燈從旁邊來。
func _come_from_far(delta: float, player: TdPlayer) -> void:
	if _run_left > 0.0:
		_run(delta, player)
		return
	if not _hazards.is_empty():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	if _count >= int(num(&"far_count")) + int(is_enraged):
		if move_time >= RECOVER_TIME:
			_begin(Move.STALK)
		return
	_count += 1
	var way := _longest_way(player.ground)
	var gap := _clear_run(player.ground, -way)
	# 玩家貼著邊時後面沒有路，退到站得下的地方就好。
	while gap > 0.0 and not map.fits(player.ground - way * gap, wall_radius()):
		gap -= 8.0
	var from := player.ground - way * maxf(gap, 0.0)
	var hit_by := _far_lane(from, way)
	place(from)
	aim = way
	_is_far = true
	hit_by.hits = false
	hit_by.burst.connect(func(done: TdHazard) -> void:
		_is_far = false
		_run_left = done.reach)
	if move == Move.BOTH:
		var other := way.orthogonal()
		_far_lane(player.ground - other * _clear_run(player.ground, -other), other)


func _far_lane(from: Vector2, way: Vector2) -> TdHazard:
	var lane := _hazard(TdHazard.Shape.LANE, from, _clear_run(from, way), num(&"far_harm"))
	lane.aim = way
	lane.half_width = LANE_HALF
	lane.windup = maxf(_soon(num(&"far_wait")), CHASE_LEAST)
	return lane


## 路最長的方向，看得到燈從多遠的地方來。頭尾輪流。
func _longest_way(at: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var longest := 0.0
	for index: int in 4:
		var way := Vector2.from_angle(PI * 0.25 * index)
		var length := _clear_run(at, way) + _clear_run(at, -way)
		if length > longest:
			longest = length
			best = way
	return best if _count % 2 == 0 else -best


## 還在遠處時只看得到兩盞燈，衝過來才看得到車頭。
func _animate_move() -> void:
	var clear := 0.35 if _is_far and move in [Move.FAR, Move.BOTH] else 1.0
	figure.self_modulate.a = move_toward(
		figure.self_modulate.a, clear, get_physics_process_delta_time() * FADE
	)
	if move in [Move.FAR, Move.BOTH] and not has_stopped:
		show_frame("run" if _run_left > 0.0 else "idle", _walk_phase if _run_left > 0.0 else _clock)
		return
	super._animate_move()


func lamps() -> Array[DreamLamp]:
	var found := super.lamps()
	if is_alive() and not has_stopped:
		var power := 3.4 if is_rushing() else 2.2
		found.append(DreamLamp.create(
			ground + aim * 60.0, 26.0, 230.0, Color(1.0, 0.94, 0.78), power
		))
	return found
