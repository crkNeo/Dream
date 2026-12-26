class_name TdBossReturns
extends TdBoss
## Paul 的王「來退貨的人」。場上立著幾扇門，牠走進一扇，從另一扇衝出來。
## 丟過來的退貨箱會擋路，也擋得住牠：躲在箱子後面，牠會自己撞上去。
## 每 12 秒會開錯一次門，門後是牆，那是破綻。

enum Step { ENTER, KNOCK, OUT }

const DOORS_MOST := 5
const DOOR_FAR := 208.0
const DOOR_NEAR := 104.0
## 走到門邊多近就算進去了。繞不過去時，過了這麼久也算。
const DOOR_REACH := 46.0
const DOOR_LIMIT := 0.9
const THROW_EVERY := 0.55
const DOORS_REST := 0.35
## 所有的門一起開時，紅線只到主角身後一點，另一邊才有路可以走。
const DOORS_PAST := 26.0

var doors: Array[TdDoor] = []
var parcels: Array[TdParcel] = []
## 在門裡面。看不到牠，但是打得到那扇門就打得到牠。
var is_inside := false

var _room: TdRoom
var _more: ReturnsData
var _step := Step.ENTER
var _leg := 0.0
var _door: TdDoor


func furnish(room: TdRoom) -> void:
	_room = room
	_more = data as ReturnsData
	# 比掉裝備的程式更早聽到，東西才不會掉在門裡。
	defeated.connect(_on_beaten)
	for index: int in DOORS_MOST:
		var cell := _door_cell(TAU * index / DOORS_MOST + 0.3)
		if cell.x < 0:
			continue
		var door := TdDoor.create(TdMap.cell_center(cell), room)
		map.block(cell, true)
		doors.append(door)
		room.world.add_child(door)


## 從遠到近，找一格四周都空著的。沒有就回傳 (-1, -1)。
func _door_cell(turn: float) -> Vector2i:
	var gap := DOOR_FAR
	while gap >= DOOR_NEAR:
		var cell := TdMap.cell_of(ground + Vector2.from_angle(turn) * gap)
		if _is_roomy(cell):
			return cell
		gap -= 8.0
	return Vector2i(-1, -1)


## 四周八格都能走，放了東西也不會把路堵死。
func _is_roomy(cell: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if not map.is_walkable(cell + Vector2i(x, y)):
				return false
	var at := TdMap.cell_center(cell)
	for keep: Vector2i in [map.start_cell, map.exit_cell]:
		if at.distance_to(TdMap.cell_center(keep)) < TdMap.TILE * 2.5:
			return false
	return true


func lamps() -> Array[DreamLamp]:
	var found := super.lamps()
	for door: TdDoor in doors:
		if door.part == "open":
			var at := door.ground + Vector2(0, 14)
			found.append(DreamLamp.create(at, 34.0, 170.0, Color(1.0, 0.76, 0.4), 2.6))
	return found


# ---- 挑招 ----


func _all_moves() -> Array[Move]:
	return [Move.VISIT, Move.THROW, Move.SWEEP]


func _rage_move() -> Move:
	return Move.DOORS


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.VISIT, Move.VISIT, Move.VISIT, Move.THROW, Move.THROW]
	if gap < data.sweep_reach:
		bag.append_array([Move.SWEEP, Move.SWEEP, Move.SWEEP])
	if is_enraged:
		bag.append_array([Move.DOORS, Move.DOORS])
	return bag


func _stumble() -> void:
	_begin(Move.WALL)


func _begin(next: Move) -> void:
	super._begin(next)
	_to(Step.ENTER)
	if next == Move.STALK:
		_leave_door(_room.player.ground - ground)
		_shut_all()


## 停下來時，擋路的箱子先收掉，客人和主角才走得過去。
func _stop() -> void:
	while not parcels.is_empty():
		_smash(parcels[0])
	super._stop()


func _enter(next: State) -> void:
	super._enter(next)
	if next == State.DEAD:
		while not parcels.is_empty():
			_smash(parcels[0])


## 倒在門的正面，東西才不會被門板擋住。
func _on_beaten() -> void:
	_leave_door(Vector2.ONE)


func _act(delta: float, player: TdPlayer) -> void:
	_leg += delta
	match move:
		Move.VISIT:
			_visit(delta, player)
		Move.THROW:
			_throw(player)
		Move.DOORS:
			_open_all(delta, player)
		Move.WALL:
			_hit_wall(delta, player)
		_:
			super._act(delta, player)


func _to(step: Step) -> void:
	_step = step
	_leg = 0.0


# ---- 門 ----


func _nearest_door(at: Vector2) -> TdDoor:
	var best := doors[0]
	for door: TdDoor in doors:
		if door.ground.distance_to(at) < best.ground.distance_to(at):
			best = door
	return best


func _knock_all(seconds: float) -> void:
	for door: TdDoor in doors:
		door.knock(seconds)


func _shut_all() -> void:
	for door: TdDoor in doors:
		door.turn("shut")


## 跑到門邊。到了就回傳真。
func _run_to(delta: float, door: TdDoor) -> bool:
	var offset := door.ground - ground
	if offset.length() <= DOOR_REACH or _leg >= DOOR_LIMIT:
		return true
	aim = offset.normalized()
	_walk(aim * _more.door_run * _haste() * delta)
	return false


func _go_in(door: TdDoor) -> void:
	is_inside = true
	_door = door
	place(door.ground)
	_room.effects.dust(door.ground, 10)


## 站到門外，way 是往哪邊出來。
func _leave_door(way: Vector2) -> void:
	if not is_inside:
		return
	is_inside = false
	aim = way.normalized() if way != Vector2.ZERO else Vector2.ONE.normalized()
	place(_front_of(_door, aim))


## 門佔住一格，出來的位置要站得下。旁邊都空著，一定找得到。
func _front_of(door: TdDoor, way: Vector2) -> Vector2:
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		for gap: int in range(20, 60, 4):
			var spot := door.ground + way.rotated(turn) * gap
			if map.fits(spot, wall_radius()):
				return spot
	return door.ground


## 從這扇門往主角畫一條紅線。
func _lane_from(door: TdDoor, player: TdPlayer, power: float) -> TdHazard:
	var way := (player.ground - door.ground).normalized()
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	var from := _front_of(door, way)
	# 出來的位置可能偏一點，從那裡重新對準。
	if from.distance_to(player.ground) > 8.0:
		way = (player.ground - from).normalized()
	var lane := _hazard(TdHazard.Shape.LANE, from, _clear_run(from, way), power)
	lane.aim = way
	lane.half_width = LANE_HALF
	return lane


# ---- 招式 ----


## 走進一扇門，所有的門一起響，然後從其中一扇衝出來。
func _visit(delta: float, player: TdPlayer) -> void:
	match _step:
		Step.ENTER:
			var near := _nearest_door(ground)
			if _run_to(delta, near):
				_go_in(near)
				_knock_all(_more.knock_time)
				_to(Step.KNOCK)
		Step.KNOCK:
			if _leg >= _more.knock_time / _haste():
				_open_one(player)
				_to(Step.OUT)
		Step.OUT:
			if _run_left > 0.0:
				_run(delta, player)
				return
			if not _hazards.is_empty():
				return
			_pause -= delta
			if _pause > 0.0:
				return
			_count += 1
			if _count >= data.chase_count + (1 if is_enraged else 0):
				_begin(Move.STALK)
			else:
				_to(Step.ENTER)


func _open_one(player: TdPlayer) -> void:
	var others := doors.filter(func(door: TdDoor) -> bool: return door != _door)
	_door = others[_rng.randi() % others.size()]
	place(_door.ground)
	_door.turn("open")
	var lane := _lane_from(_door, player, data.chase_damage)
	lane.windup = maxf(data.chase_windup / _haste(), CHASE_LEAST)
	lane.hits = false
	lane.burst.connect(func(done: TdHazard) -> void:
		# 就站在紅線的起點，衝出來的路才跟預告一樣。
		is_inside = false
		aim = done.aim
		place(done.ground)
		_run_left = done.reach
		_room.effects.dust(ground, 18))


## 衝到底。前面是退貨箱的話，箱子撞壞，牠也愣住。
func _on_run_end() -> void:
	_shut_all()
	for box: TdParcel in parcels:
		# 用整個身體判斷，只有肩膀擦到箱子也算撞上。
		var area := Rect2(Vector2(box.cell) * TdMap.TILE, Vector2.ONE * TdMap.TILE)
		area = area.grow(wall_radius())
		if area.has_point(ground + aim * 10.0) or area.has_point(ground + aim * 20.0):
			_smash(box)
			_pause = _more.crash_time
			Feel.shake(6.0)
			return


func _throw(player: TdPlayer) -> void:
	var beat := THROW_EVERY / _haste()
	if _count < _more.box_count + (1 if is_enraged else 0):
		var offset := player.ground - ground
		if offset != Vector2.ZERO:
			aim = offset.normalized()
		if move_time >= _count * beat + 0.25:
			_count += 1
			_toss(player)
	elif _hazards.is_empty() and move_time >= _count * beat + RECOVER_TIME:
		_begin(Move.STALK)


func _toss(player: TdPlayer) -> void:
	var spot := _hazard(TdHazard.Shape.CIRCLE, player.ground, _more.box_reach, _more.box_damage)
	spot.windup = _more.box_windup
	spot.follow = player
	var box := TdParcel.create(ground, spot, _room)
	_room.world.add_child(box)
	spot.burst.connect(func(done: TdHazard) -> void: _land(box, TdMap.cell_of(done.ground)))


## 落地就擋路。砸在人身上、太靠近門或牆就直接壞掉，不會把人卡在裡面。
func _land(box: TdParcel, cell: Vector2i) -> void:
	var is_free := _is_roomy(cell)
	var area := Rect2(Vector2(cell) * TdMap.TILE, Vector2.ONE * TdMap.TILE)
	for node: Node in get_tree().get_nodes_in_group(&"td_enemies") + [_room.player]:
		var actor := node as TdActor
		is_free = is_free and not area.grow(actor.wall_radius() + 1.0).has_point(actor.ground)
	if not is_free:
		_break(box)
		return
	box.settle(cell)
	map.block(cell, true)
	parcels.append(box)
	if parcels.size() > _more.box_most:
		_smash(parcels[0])


func _smash(box: TdParcel) -> void:
	parcels.erase(box)
	map.block(box.cell, false)
	_break(box)


func _break(box: TdParcel) -> void:
	_room.effects.dust(TdMap.to_ground(box.position), 22)
	box.queue_free()


## 半血後：所有的門同時打開，只有一扇前面沒有紅線。牠就在那扇門裡。
func _open_all(delta: float, player: TdPlayer) -> void:
	match _step:
		Step.ENTER:
			var near := _nearest_door(ground)
			if _run_to(delta, near):
				_go_in(near)
				_knock_all(DOORS_REST)
				_to(Step.KNOCK)
		Step.KNOCK:
			if _leg >= DOORS_REST:
				_count += 1
				_burst_doors(player)
				_to(Step.OUT)
		Step.OUT:
			if not _hazards.is_empty():
				return
			if is_inside:
				_shut_all()
			if _count < _more.doors_waves:
				_knock_all(DOORS_REST)
				_to(Step.KNOCK)
			elif is_inside:
				_door.turn("open")
				_leave_door(player.ground - _door.ground)
				_leg = 0.0
			elif _leg >= RECOVER_TIME:
				_begin(Move.STALK)


func _burst_doors(player: TdPlayer) -> void:
	_door = doors[_rng.randi() % doors.size()]
	place(_door.ground)
	for door: TdDoor in doors:
		door.turn("open")
		if door == _door:
			continue
		var lane := _lane_from(door, player, _more.doors_damage)
		var gap := lane.ground.distance_to(player.ground)
		lane.reach = minf(lane.reach, gap + DOORS_PAST)
		lane.windup = _more.doors_windup / _haste()


## 破綻：挑離主角最近的門衝過去，打開才發現是牆。
func _hit_wall(delta: float, player: TdPlayer) -> void:
	if _door == null or _step == Step.ENTER:
		_door = _nearest_door(player.ground)
		_step = Step.OUT
	if _run_to(delta, _door):
		aim = (_door.ground - ground).normalized()
		_door.turn("wall")
		_begin(Move.TRIP)


# --- 畫面 -----------------------------------------------------------------


func _animate() -> void:
	visible = not is_inside
	super._animate()


func _animate_move() -> void:
	match move:
		Move.VISIT, Move.DOORS, Move.WALL:
			var is_running := _run_left > 0.0 or _step == Step.ENTER or move == Move.WALL
			show_frame("run" if is_running else "idle", _walk_phase if is_running else _clock)
		Move.THROW:
			var beat := THROW_EVERY / _haste()
			show_frame("sweep", clampf(fmod(move_time + beat - 0.25, beat) / beat, 0.0, 1.0))
		_:
			super._animate_move()
