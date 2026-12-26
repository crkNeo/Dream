class_name TdBossYesterday
extends TdBoss
## 王「昨天的自己」：和主角一模一樣，只是冷冷的藍色，後面拖著一串慢半拍的影子。
## 牠重做主角剛才的走位和出手，叫公車衝過場地，按鈴讓所有人退回幾秒前的位置。
## 破綻：重做到主角受傷的那一刻，牠也會跌倒。

const COLD := Color(0.6, 0.78, 1.0)
const EDGE := Vector3(0.35, 0.75, 1.8)
## 雨夜的場地很暗，身體自己要亮一點才看得清楚動作。
const BODY := Color(0.8, 1.0, 1.5)
const RED_BELL := Color(1.0, 0.42, 0.34)
## 影子慢幾格，一共幾個。
const TRAIL_GAP := 5
const TRAIL := 3
## 重做時受傷要隔多久，才又會跌倒一次。
const SLIP_GAP := 5.0
const BUS_HALF := 430.0
const BUS_PAUSE := 0.35

## 半血後的那一個，重做更早之前的動作。
var older: TdEcho

var _echo := TdEcho.new()
var _older := TdEcho.new()
var _room: TdRoom
var _own := TdTape.new()
var _since_slip := 0.0
## 按鈴時所有人要回去的地方。
var _back_player := Vector2.ZERO
var _back_self := Vector2.ZERO
var _bell_circle: TdHazard
var _mark: TdEcho.Target
var _is_along_x := false
var _shadows: Array[TdEcho.Shade] = []
var _past: Array[TdEcho.Pose] = []
## 停下來之後，上一格站在哪裡，用來看有沒有在走。
var _was_at := Vector2.INF
## 放下燈、站起來讓路之後，就不再蹲著。
var _has_left := false


func make_boss(from_data: BossData) -> void:
	super.make_boss(from_data)
	radius = 11.0
	tall = 48.0
	_is_along_x = _rng.randf() < 0.5


func furnish(host: TdRoom) -> void:
	_room = host


func _exit_tree() -> void:
	_drop_older()
	for shade: TdEcho.Shade in _shadows:
		shade.queue_free()
	_shadows.clear()


func lamps() -> Array[DreamLamp]:
	var found := super.lamps()
	# 停下來之後，牠的燈也跟著主角的一起亮、一起暗。
	var power := 1.5 * (_room.player.glow if has_stopped else 1.0)
	found.append(DreamLamp.create(ground, 30.0, 120.0, COLD, power))
	return found


## 主角站得下的地方牠都要站得下，不然貼著牆重做會卡住。
func wall_radius() -> float:
	return minf(radius, 9.0)


func _yesterday() -> YesterdayData:
	return data as YesterdayData


func _act(delta: float, player: TdPlayer) -> void:
	_since_slip += delta
	match move:
		Move.ECHO, Move.TWICE:
			_redo(delta, player)
		Move.BUS:
			_drive(player)
		Move.BELL:
			_ring(player)
		_:
			super._act(delta, player)


func _all_moves() -> Array[Move]:
	return [Move.ECHO, Move.BUS, Move.BELL, Move.SWEEP]


func _rage_move() -> Move:
	return Move.TWICE


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.ECHO, Move.ECHO, Move.BUS, Move.BUS, Move.BELL]
	if gap < _yesterday().sweep_reach + 20.0:
		bag.append_array([Move.SWEEP, Move.SWEEP])
	if is_enraged:
		bag.append_array([Move.TWICE, Move.TWICE])
	return bag


func _begin(next: Move) -> void:
	super._begin(next)
	if next != Move.TWICE:
		_drop_older()


func _clear_hazards() -> void:
	super._clear_hazards()
	_bell_circle = null
	# 被打斷就不會倒退了，倒退的記號也要收掉。
	if is_instance_valid(_mark):
		_mark.queue_free()
	_drop_older()


func _drop_older() -> void:
	if older != null:
		older.stop()
		older = null


# --- 重做一遍 -------------------------------------------------------------


## 站到主角幾秒前的位置，照著走、照著揮。每一下出手的紅色範圍一開始就全部畫出來。
func _redo(delta: float, player: TdPlayer) -> void:
	var numbers := _yesterday()
	if _count == 0:
		_count = 1
		_start_echo(_echo, player.tape.slice(numbers.echo_time, numbers.echo_time))
		var span := numbers.echo_time
		# 紀錄不夠長時，兩個自己會疊在一起，就只出一個。
		var has_older := player.tape.beats.size() >= int(span * 2.0 * TdTape.RATE)
		if move == Move.TWICE and has_older:
			_start_echo(_older, player.tape.slice(span * 2.0, span))
			older = _older
			older.show_body(self, get_parent())
		if not _echo.is_empty():
			_leave_ghost()
			place(_echo.first().ground)
	var is_done := _echo.advance(delta)
	if older != null:
		is_done = older.advance(delta) and is_done
	var pose := _echo.now()
	if pose != null:
		# 直接放過去，紀錄裡有倒退時才不會被牆擋住。兩格紀錄中間可能切過牆角，那一刻先不動。
		if map.fits(pose.ground, wall_radius()):
			place(pose.ground)
		aim = pose.aim
		if pose.action == "hurt" and _since_slip >= SLIP_GAP and _echo.has_begun():
			_since_slip = 0.0
			_clear_hazards()
			_stumble()
			return
	if is_done and _hazards.is_empty():
		_drop_older()
		if _pause == 0.0:
			_pause = move_time
		if move_time >= _pause + RECOVER_TIME:
			_begin(Move.STALK)


func _start_echo(echo: TdEcho, beats: Array[TdTape.Beat]) -> void:
	var numbers := _yesterday()
	echo.start(beats, numbers.echo_wait, numbers.echo_pace * _haste())
	for strike: Vector2i in echo.strikes(numbers.echo_strikes, numbers.echo_gap):
		var beat := beats[strike.x]
		var fan := _hazard(
			TdHazard.Shape.SECTOR, beat.ground, numbers.echo_reach, numbers.echo_damage
		)
		fan.aim = beat.aim
		fan.half_angle = deg_to_rad(numbers.echo_half_angle)
		fan.windup = strike.y / 1000.0


## 從原地跳到別的地方，留一個殘影，看得出來牠是從哪裡走的。
func _leave_ghost() -> void:
	if _room != null and figure != null:
		_room.effects.ghost(self, figure.material.duplicate() as ShaderMaterial, COLD)


# --- 公車 -----------------------------------------------------------------


## 紅線一直一橫輪流，公車沿著線衝過去。
func _drive(player: TdPlayer) -> void:
	var numbers := _yesterday()
	if not _hazards.is_empty():
		return
	if _count > 0 and move_time < BUS_PAUSE:
		return
	if _count >= numbers.bus_count + (1 if is_enraged else 0):
		if move_time >= BUS_PAUSE + RECOVER_TIME:
			_begin(Move.STALK)
		return
	_count += 1
	_is_along_x = not _is_along_x
	var way := Vector2.RIGHT if _is_along_x else Vector2.DOWN
	var middle := map.center
	var from := Vector2(middle.x, player.ground.y) if _is_along_x else Vector2(
		player.ground.x, middle.y
	)
	var lane := _hazard(
		TdHazard.Shape.LANE, from - way * BUS_HALF, BUS_HALF * 2.0, numbers.bus_damage
	)
	lane.aim = way
	lane.half_width = numbers.bus_half_width
	lane.windup = numbers.bus_windup * (1.0 if _count == 1 else 0.85) / _haste()
	lane.knockback = 320.0
	if _room != null:
		get_parent().add_child(TdBus.create(_room, lane, not _is_along_x))


func _on_hazard_burst(hazard: TdHazard) -> void:
	super._on_hazard_burst(hazard)
	if move == Move.BUS:
		move_time = 0.0


# --- 按鈴 -----------------------------------------------------------------


## 按下車鈴。先畫出每個人要被拉回哪裡，時間到一起倒退，腳下那一圈再砸下來。
func _ring(player: TdPlayer) -> void:
	var numbers := _yesterday()
	if _count == 0:
		_count = 1
		var then := player.tape.ago(numbers.bell_back)
		_back_player = then.ground if then != null else player.ground
		var own := _own.ago(numbers.bell_back)
		_back_self = own.ground if own != null else ground
		_bell_circle = _hazard(
			TdHazard.Shape.CIRCLE, _back_player, numbers.bell_reach, numbers.bell_damage
		)
		_bell_circle.windup = numbers.bell_wait + numbers.bell_after
		if _room != null:
			_mark = TdEcho.Target.new()
			_mark.life = numbers.bell_wait
			_mark.position = TdMap.to_screen(_back_player).round()
			_mark.dress(player, _room.lights.figure_material(player.sheet, false))
			get_parent().add_child(_mark)
			_room._say(self, "叮。退回 %d 秒前" % roundi(numbers.bell_back), RED_BELL)
	if _count == 1 and move_time >= numbers.bell_wait:
		_count = 2
		_leave_ghost()
		if _room != null:
			_room.effects.ghost(player, _room.lights.figure_material(player.sheet, false), COLD)
			_room.lights.flash(_back_player, COLD, 260.0, 2.6, 0.3)
		player.place(_back_player)
		place(_back_self)
	if _count == 2 and _hazards.is_empty() and move_time >= (
		numbers.bell_wait + numbers.bell_after + RECOVER_TIME
	):
		_begin(Move.STALK)


# --- 畫面 -----------------------------------------------------------------


## 影子跟著遊戲時間走，停頓時不會追上本人，畫面更新率也不影響間隔。
func tick(delta: float) -> void:
	super.tick(delta)
	if figure != null:
		_trail()


## 記下自己走過哪裡，按鈴時才知道要退回哪。
func _think(delta: float, player: TdPlayer) -> void:
	super._think(delta, player)
	_own.record(self, delta)


## 用的是主角的動作圖，沒有王專用的那幾個動作。
func _animate() -> void:
	if sheet == null:
		return
	match state:
		State.SLEEP:
			show_frame("idle", _clock * 0.5)
		State.SWOON:
			show_frame("hurt", 0.99)
		State.DEAD:
			show_frame("down", minf(state_time * 1.6, 0.99))
		_:
			_animate_move()
	figure.self_modulate = BODY
	set_effect(&"white", 0.55 if _flash_left > 0.0 and is_alive() else 0.0)
	set_effect(&"dread", clampf(panic_count() / 20.0, 0.0, 0.5))
	set_effect(&"blush", 1.0 if is_in_love() else charm_ratio() * 0.6)
	var edge := EDGE
	if is_in_love():
		edge = LOVE_EDGE
	elif is_weak():
		edge = WEAK_EDGE
	set_effect_color(&"outline_light", edge)
	set_effect_color(&"edge_light", edge * 0.5)
	set_effect(&"dissolve", clampf((state_time - 0.5) / 1.6, 0.0, 1.0) if state == State.DEAD else 0.0)


## 停下來之後和照鏡子一樣：主角舉燈，牠也舉燈；主角放下，牠也放下。
func _mirror() -> void:
	var is_moving := _was_at != Vector2.INF and ground.distance_to(_was_at) > 0.01
	_was_at = ground
	_has_left = _has_left or (is_moving and grip > 0.9)
	if is_moving:
		show_frame("walk", _clock * 1.6)
	elif cower > 0.05:
		show_frame("cast", cower * 0.3)
	elif grip > 0.05 and not _has_left:
		show_frame("down", grip * 0.5)
	else:
		show_frame("idle", _clock)


func _animate_move() -> void:
	if has_stopped:
		_mirror()
		return
	match move:
		Move.ECHO, Move.TWICE:
			var pose := _echo.now()
			if pose == null:
				show_frame("idle", _clock)
				return
			action = pose.action
			frame = pose.frame
			figure.region_rect = sheet.region(action, frame, FigureSheet.direction_of(aim))
		Move.BUS:
			show_frame("cast", minf(move_time * 1.4, 0.99))
		Move.BELL:
			show_frame("throw", minf(move_time * 1.2, 0.6))
		Move.SWEEP:
			var windup := data.sweep_windup / _haste()
			var part := move_time / windup * 0.3
			if move_time > windup:
				part = 0.42 + (move_time - windup) / RECOVER_TIME * 0.57
			show_frame("attack_1", minf(part, 0.99))
		Move.TRIP:
			if move_time < TRIP_TIME:
				show_frame("down", move_time / TRIP_TIME * 0.99)
			elif move_time < TRIP_TIME + data.weak_time:
				show_frame("down", 0.99)
			else:
				var part := (move_time - TRIP_TIME - data.weak_time) / RISE_TIME
				show_frame("down", clampf(1.0 - part, 0.0, 0.99))
		_:
			show_frame("walk" if is_walking() else "idle", _walk_phase * 1.6 if is_walking() else _clock)


func is_walking() -> bool:
	return move == Move.STALK and state == State.APPROACH and _stride > 0.0


## 身後拖著幾個慢半拍的自己。塗成全黑也看得出來：主角只有一個，牠有好幾個。
func _trail() -> void:
	var pose := TdEcho.Pose.new()
	pose.spot = position
	pose.region = figure.region_rect
	_past.push_front(pose)
	if _past.size() > TRAIL_GAP * TRAIL + 1:
		_past.pop_back()
	while _shadows.size() < TRAIL:
		var shade := TdEcho.Shade.new()
		shade.dress(self)
		get_parent().add_child(shade)
		_shadows.append(shade)
	for index: int in _shadows.size():
		var then := _past[mini((index + 1) * TRAIL_GAP, _past.size() - 1)]
		var fade := 0.42 - 0.11 * index
		if not is_alive():
			fade *= clampf(1.0 - state_time, 0.0, 1.0)
		_shadows[index].copy(then, fade if then.spot.distance_to(position) > 2.0 else 0.0)
