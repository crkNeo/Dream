class_name TdBossCoat
extends TdBoss
## 開場：你就是第一晚的那隻王。走動、揮開、踩下去、撞過去都由玩家決定。

## 踩過、揮過、撞過的地方。擋路的東西會碎。
signal crushed(at: Vector2, reach: float)
signal acted(act: Move)

## 早一點按也算數。
const BUFFER := 0.25
const KEYS: Dictionary[StringName, Move] = {
	&"skill_1": Move.SWEEP, &"skill_2": Move.STOMP, &"dodge": Move.CHASE,
}

## 檢查和錄影自己填方向和招式，不讀按鍵。
var scripted := false
## 還沒輪到玩家動，或已經動不了。
var is_locked := false
var way := Vector2.ZERO
var facing := Vector2.LEFT
var spot := Vector2.ZERO
## 演出時擺的姿勢，空的就照平常。
var pose := ""
var pose_part := 0.0

var _wish := Move.STALK
var _wish_left := 0.0


func press(act: Move) -> void:
	_wish = act
	_wish_left = BUFFER


func _physics_process(delta: float) -> void:
	if not scripted and not is_locked:
		_read_keys()
	super(delta)


func _read_keys() -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	way = TdMap.to_ground(stick).normalized()
	for key: StringName in KEYS:
		if Input.is_action_just_pressed(key):
			press(KEYS[key])
	if not InputSetup.using_pad:
		spot = TdMap.to_ground(get_global_mouse_position())
		if spot.distance_to(ground) > 6.0:
			facing = (spot - ground).normalized()
		return
	var aiming := TdMap.to_ground(
		Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	).normalized()
	if aiming != Vector2.ZERO:
		facing = aiming
	elif way != Vector2.ZERO:
		facing = way
	spot = ground + facing * 90.0


func _think(delta: float, player: TdPlayer) -> void:
	if has_stopped or is_locked:
		return
	if state != State.APPROACH:
		_enter(State.APPROACH)
	move_time += delta
	_wish_left -= delta
	match move:
		Move.SWEEP:
			if _hazards.is_empty() and move_time >= _wait() + (data as CoatData).swing_rest:
				_begin(Move.STALK)
		Move.STOMP:
			_leap()
		Move.CHASE:
			_ram(delta, player)
		_:
			_roam(delta)


func _wait() -> float:
	return data.sweep_windup / _haste()


func _roam(delta: float) -> void:
	if _wish_left > 0.0:
		_wish_left = 0.0
		_act_out(_wish)
		return
	if way != Vector2.ZERO:
		_walk(way * (data as CoatData).walk_speed * delta)
		aim = aim.slerp(way, 1.0 - exp(-14.0 * delta)).normalized()
	elif facing != Vector2.ZERO:
		aim = aim.slerp(facing, 1.0 - exp(-10.0 * delta)).normalized()


func _act_out(act: Move) -> void:
	aim = facing
	_begin(act)
	acted.emit(act)
	_from = ground
	var coat := data as CoatData
	match act:
		Move.SWEEP:
			var fan := _hazard(TdHazard.Shape.SECTOR, ground, data.sweep_reach, data.sweep_damage)
			fan.half_angle = deg_to_rad(data.sweep_half_angle)
			fan.windup = _wait()
			fan.knockback = data.sweep_push
		Move.STOMP:
			var far := (spot - ground).limit_length(coat.stomp_far)
			var foot := _hazard(
				TdHazard.Shape.CIRCLE, ground + far, data.stomp_radius, data.stomp_damage
			)
			foot.windup = data.stomp_windup / _haste()
		Move.CHASE:
			var lane := _hazard(TdHazard.Shape.LANE, ground, coat.rush_reach, data.chase_damage)
			lane.half_width = LANE_HALF
			lane.windup = data.chase_windup
			lane.hits = false
			lane.burst.connect(func(done: TdHazard) -> void: _run_left = done.reach)


func _leap() -> void:
	if _hazards.is_empty():
		if move_time >= (data as CoatData).stomp_rest:
			_begin(Move.STALK)
		return
	var part := clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0)
	_go(_from.lerp(_hazards[0].ground - aim * 18.0, smoothstep(0.05, 0.95, part)))


func _ram(delta: float, player: TdPlayer) -> void:
	if _run_left > 0.0:
		# 先把前面的東西撞碎，才不會被一張病床卡住。
		crushed.emit(ground + aim * 30.0, 30.0)
		_run(delta, player)
	elif _hazards.is_empty() and move_time >= (data as CoatData).rush_rest:
		_begin(Move.STALK)


func _on_hazard_burst(hazard: TdHazard) -> void:
	super(hazard)
	if hazard.shape == TdHazard.Shape.LANE:
		return
	var is_fan := hazard.shape == TdHazard.Shape.SECTOR
	crushed.emit(hazard.ground + (hazard.aim * hazard.reach * 0.5 if is_fan else Vector2.ZERO),
		hazard.reach * (0.75 if is_fan else 1.0))


func _animate_move() -> void:
	if pose != "":
		show_frame(pose, pose_part)
	elif move == Move.STALK and not has_stopped and way == Vector2.ZERO:
		show_frame("idle", _clock * 0.5)
	else:
		super()
