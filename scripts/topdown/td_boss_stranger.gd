class_name TdBossStranger
extends TdBoss
## Theo 的王「認不得的人」。每隔一陣子，牠會變成好幾個人圍住主角，只有真的撐著黃傘。
## 打中真的，牠愣住，那是破綻；打到假的，會散成便條爆開。
## 半血後傘也收起來，只有真的腳下還有傘的影子。

enum Step { WALK, RUSH, REST }

const RING_FAR := 124
const RING_NEAR := 60
const RING_SPEED := 170.0
## 每秒繞幾度（弧度）。
const RING_TURN := 0.75
## 紅線只到主角身後一點，旁邊才有路可以走。
const RUSH_PAST := 26.0
const FLY_TIME := 0.2
const SHADE := Color(0.05, 0.02, 0.06, 0.62)
const SHADE_EDGE := Color(1.0, 0.8, 0.3, 0.55)

var doubles: Array[TdDouble] = []
var umbrella: TdUmbrella

var _room: TdRoom
var _more: StrangerData
var _step := Step.WALK
var _leg := 0.0
var _center := Vector2.ZERO
## 牠一開始站的地方，在場地中間。
var _guard_spot := Vector2.ZERO
var _turn := 0.0
var _way := 1.0
## 圈上每個人的位置：x 是角度，y 是離中心多遠。
var _slots: Array[Vector2] = []
var _mine := 0
## 每個假的站在圈上第幾個位置。
var _seats: Dictionary[TdDouble, int] = {}
## 傘飛出去的路，和飛了幾成。
var _fly_from := Vector2.ZERO
var _fly_to := Vector2.ZERO
## 傘落地的地方。沒落地就是 INF。
var _lain := Vector2.INF
var _fly_part := 1.0
var _is_away := false
## 每個假的拉的紅線。
var _lanes: Dictionary[TdDouble, TdHazard] = {}


func furnish(room: TdRoom) -> void:
	_room = room
	_more = data as StrangerData
	_guard_spot = ground
	umbrella = TdUmbrella.create(room)
	room.world.add_child(umbrella)
	_hold_umbrella(0.0)


func tick(delta: float) -> void:
	super.tick(delta)
	_hold_umbrella(delta)
	for double: TdDouble in doubles.duplicate():
		double.tick(delta)
		if double.is_queued_for_deletion():
			doubles.erase(double)


## 現在混在一圈人裡面。
func is_mixed() -> bool:
	return is_alive() and move == Move.SPLIT and _step != Step.REST


## 混在人群裡時先不跳恐慌的數字，不然看數字就知道哪個是真的。散開後再一次顯示。
func _report_panic() -> void:
	if not is_mixed():
		super._report_panic()


## 半血也等散開後才算，不然線索會中途從傘換成影子。只剩最後一點血就不等了，馬上停下來。
func _after_hurt(was_alive: bool) -> void:
	var is_last := least_health > 0.0 and health <= least_health
	if is_last or not (is_alive() and is_mixed()):
		super._after_hurt(was_alive)


## 鏡頭平常會往王那邊靠；混在人群裡時改成往圈子中間靠。
func camera_spot() -> Vector2:
	return TdMap.to_screen(_center) if is_mixed() else position


func receive(hit: HitInfo, direction: Vector2) -> bool:
	var was_mixed := is_mixed()
	var landed := super.receive(hit, direction)
	if landed and was_mixed and is_mixed() and state == State.APPROACH and hit.amount > 0.0:
		# 被認出來了：其他人散掉，牠愣在原地。
		_clear_hazards()
		_begin(Move.TRIP)
	return landed


# ---- 挑招 ----


func _all_moves() -> Array[Move]:
	return [Move.NOTES, Move.UMBRELLA, Move.SWEEP]


func _rage_move() -> Move:
	return Move.SPLIT


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.NOTES, Move.NOTES, Move.UMBRELLA, Move.UMBRELLA]
	if gap < data.sweep_reach:
		bag.append_array([Move.SWEEP, Move.SWEEP, Move.SWEEP])
	if is_enraged:
		bag.append(Move.SPLIT)
	return bag


## 該露出破綻了，不過要主角自己認出來。
func _stumble() -> void:
	_begin(Move.SPLIT)


func _begin(next: Move) -> void:
	super._begin(next)
	_to(Step.WALK)
	_is_away = false
	for double: TdDouble in doubles:
		if double.is_alive():
			double.fade_out()
	if next == Move.SPLIT:
		_split()


func _to(step: Step) -> void:
	_step = step
	_leg = 0.0


func _act(delta: float, player: TdPlayer) -> void:
	_leg += delta
	match move:
		Move.SPLIT:
			_mix(delta, player)
		Move.NOTES:
			_stick_notes(player)
		Move.UMBRELLA:
			_lend(player)
		_:
			super._act(delta, player)


# ---- 認錯人 ----


func _split() -> void:
	_turn = _rng.randf() * TAU
	_way = 1.0 if _rng.randf() < 0.5 else -1.0
	_seats.clear()
	_lanes.clear()
	var count := _more.doubles_count + (1 if is_enraged else 0)
	var away := _guard_spot - _room.player.ground
	for pull: float in [0.0, 40.0, 80.0, 120.0, 160.0]:
		# 主角站在邊邊時，圈子往場地中間挪，才圍得滿。
		_center = _room.player.ground + away.limit_length(pull)
		_slots = _seats_around(_center, count)
		if _slots.size() == count:
			break
	if _slots.size() < 2:
		# 圍不成一圈，改用別招。
		_begin(Move.NOTES)
		return
	_room.effects.dust(ground, 24)
	_room.drop_tickets(self)
	_mine = _rng.randi() % _slots.size()
	for index: int in _slots.size():
		var spot := _spot(index)
		_room.effects.dust(spot, 14)
		if index == _mine:
			place(spot)
			aim = (_center - spot).normalized()
			continue
		var double := TdDouble.create(self, spot)
		double.aim = (_center - spot).normalized()
		double.has_shadow = not is_enraged
		double.mistaken.connect(_on_mistaken.bind(double))
		doubles.append(double)
		_seats[double] = index
		_room.world.add_child(double)
		double._animate()


func _seats_around(center: Vector2, count: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for index: int in count:
		var turn := TAU * index / count
		for gap: int in range(RING_FAR, RING_NEAR - 1, -8):
			var spot := center + Vector2.from_angle(_turn + turn) * gap
			if map.fits(spot, wall_radius()) and map.has_line(center, spot):
				found.append(Vector2(turn, gap))
				break
	return found


func _spot(index: int) -> Vector2:
	return _center + Vector2.from_angle(_turn + _slots[index].x) * _slots[index].y


## 打到假的：原地留下一張便條，馬上爆開。同一下也打停了真的，就不爆了。
func _on_mistaken(at: Vector2, double: TdDouble) -> void:
	if has_stopped:
		return
	# 人散掉了，牠拉的那條紅線也不算了。
	if is_instance_valid(_lanes.get(double)):
		_hazards.erase(_lanes[double])
		_lanes[double].queue_free()
	var note := _note(at, _more.note_reach + 6.0, _more.wrong_damage)
	note.windup = _more.wrong_windup


func _mix(delta: float, player: TdPlayer) -> void:
	match _step:
		Step.WALK:
			_circle(delta, player)
			if _leg >= _more.doubles_time / _haste():
				_rush_in(player)
				_to(Step.RUSH)
		Step.RUSH:
			if not _hazards.is_empty():
				return
			for double: TdDouble in doubles:
				if double.is_alive():
					double.fade_out()
			_to(Step.REST)
		Step.REST:
			if _hazards.is_empty() and _leg >= RECOVER_TIME:
				_weak_clock = maxf(data.weak_every - _more.doubles_again, 0.0)
				_begin(Move.STALK)


## 所有人繞著同一個中心慢慢走，臉都朝著主角。
func _circle(delta: float, player: TdPlayer) -> void:
	_turn += RING_TURN * _way * delta
	var before := ground
	# 不留鞋印，不然跟著鞋印就認得出來。
	shift((_spot(_mine) - ground).limit_length(RING_SPEED * delta))
	_walk_phase += ground.distance_to(before) / 92.0
	_look_at(self, player)
	for double: TdDouble in doubles:
		if double.is_alive():
			double.walk((_spot(_seats[double]) - double.ground).limit_length(RING_SPEED * delta))
			_look_at(double, player)


func _look_at(walker: TdEnemy, player: TdPlayer) -> void:
	if player.ground.distance_to(walker.ground) > 4.0:
		walker.aim = (player.ground - walker.ground).normalized()


## 每個人各拉一條紅線，一起衝過來。
func _rush_in(player: TdPlayer) -> void:
	var walkers: Array[TdEnemy] = [self]
	for double: TdDouble in doubles:
		if double.is_alive():
			walkers.append(double)
	for walker: TdEnemy in walkers:
		var gap := player.ground.distance_to(walker.ground)
		var way := walker.aim if gap < 4.0 else (player.ground - walker.ground) / gap
		var length := minf(_clear_run(walker.ground, way), gap + RUSH_PAST)
		var lane := _hazard(TdHazard.Shape.LANE, walker.ground, length, _more.doubles_damage)
		lane.aim = way
		lane.half_width = LANE_HALF
		lane.windup = _more.doubles_windup / _haste()
		walker.aim = way
		if walker != self:
			_lanes[walker as TdDouble] = lane
			continue
		lane.burst.connect(func(done: TdHazard) -> void:
			if is_mixed():
				_go(done.ground + done.aim * done.reach))


# ---- 便條和傘 ----


func _note(at: Vector2, reach: float, power: float) -> TdHazard:
	var hazard := _hazard(TdHazard.Shape.CIRCLE, at, reach, power)
	hazard.knockback = 90.0
	var atlas := _room.theme.atlas
	if atlas != null:
		var slice: Array = atlas.parts["king_note"][0]
		var paper := Sprite2D.new()
		paper.texture = atlas.albedo
		paper.centered = false
		paper.region_enabled = true
		paper.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
		paper.offset = Vector2(slice[4], slice[5])
		hazard.add_child(paper)
	return hazard


## 便條一張一張貼在主角腳下，要一直走。
func _stick_notes(player: TdPlayer) -> void:
	var beat := _more.note_every / _haste()
	var offset := player.ground - ground
	if offset != Vector2.ZERO:
		aim = offset.normalized()
	if _count < _more.note_count + (2 if is_enraged else 0):
		if move_time >= _count * beat + 0.2:
			_count += 1
			var note := _note(player.ground, _more.note_reach, _more.note_damage)
			note.windup = _more.note_windup / _haste()
	elif _hazards.is_empty() and _step == Step.WALK:
		_to(Step.REST)
	elif _step == Step.REST and _leg >= RECOVER_TIME:
		_begin(Move.STALK)


## 把傘丟出去，再沿著同一條線飛回來。
func _lend(player: TdPlayer) -> void:
	if not _hazards.is_empty():
		return
	match _count:
		0:
			if player.ground.distance_to(ground) > 4.0:
				aim = (player.ground - ground).normalized()
			_throw_line(ground, aim, _clear_run(ground, aim), _more.throw_windup)
		1:
			var back := ground - _fly_to
			_throw_line(_fly_to, back.normalized(), back.length(), _more.back_windup)
		_:
			if _step == Step.WALK:
				_to(Step.REST)
			elif _leg >= RECOVER_TIME:
				_begin(Move.STALK)
			return
	_count += 1


func _throw_line(from: Vector2, way: Vector2, length: float, windup: float) -> void:
	var lane := _hazard(TdHazard.Shape.LANE, from, length, _more.throw_damage)
	lane.aim = way
	lane.half_width = LANE_HALF
	lane.windup = windup / _haste()
	lane.burst.connect(func(done: TdHazard) -> void:
		_fly_from = done.ground
		_fly_to = done.ground + done.aim * done.reach
		_fly_part = 0.0
		_is_away = _count == 1)


# --- 畫面 -----------------------------------------------------------------


func _hold_umbrella(delta: float) -> void:
	_fly_part = minf(_fly_part + delta / FLY_TIME, 1.0)
	# 傘舉在右手邊。
	var hand := ground + aim * 8.0 - aim.orthogonal() * 22.0
	umbrella.visible = not (is_mixed() and is_enraged)
	var is_down := not is_alive() or move == Move.TRIP or state == State.SWOON
	if grip > 0.85 if has_stopped else is_down:
		# 落地之後就留在那裡，不跟著牠走。
		if _lain == Vector2.INF:
			_lain = _landing()
		umbrella.lie_at(_lain)
		return
	_lain = Vector2.INF
	if has_stopped:
		_shield()
		return
	if _fly_part < 1.0:
		umbrella.show_at(_fly_from.lerp(_fly_to, _fly_part), 14.0, _clock * 40.0)
	elif _is_away:
		umbrella.show_at(_fly_to, 14.0, _clock * 26.0)
	elif move == Move.SWEEP:
		umbrella.show_at(ground + aim * 30.0, 26.0, _clock * 26.0)
	else:
		umbrella.show_at(hand, 40.0, 0.0, position.y)


## 停下來時傘擋在身前。燈舉高就縮到傘後面，燈放低，傘跟著放到地上。
func _shield() -> void:
	var reach := lerpf(30.0, 16.0, cower)
	var spot := (ground + aim * reach).lerp(_landing(), smoothstep(0.3, 0.85, grip))
	umbrella.show_at(spot, lerpf(38.0 - 10.0 * cower, 6.0, grip), 0.0)


## 放下燈之後牠會往旁邊讓，傘要放得更遠，才不會擋住牠。
func _landing() -> Vector2:
	return ground + aim.orthogonal() * (100.0 if has_stopped else 46.0) * litter


func _draw() -> void:
	if state == State.DEAD:
		return
	if not (is_mixed() and is_enraged):
		_draw_shadow()
		return
	# 看不到傘，但是影子還是一把傘。
	draw_set_transform_matrix(GROUND_BASIS)
	var edge := PackedVector2Array()
	for index: int in 33:
		var bulge := 27.0 + 4.0 * absf(sin(index * TAU / 32.0 * 4.0))
		edge.append(Vector2.from_angle(index * TAU / 32.0) * bulge)
	draw_colored_polygon(edge.slice(0, 32), SHADE)
	draw_polyline(edge, SHADE_EDGE, 1.5)
	for index: int in 4:
		var rib := Vector2.from_angle(index * PI / 4.0) * 27.0
		draw_line(-rib, rib, SHADE_EDGE * Color(1, 1, 1, 0.5), 1.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _animate() -> void:
	super._animate()
	# 恐慌和著迷會讓身體變色，大家要一起變，才看不出來。
	for double: TdDouble in doubles:
		for effect: StringName in [&"dread", &"blush"]:
			var value: Variant = (figure.material as ShaderMaterial).get_shader_parameter(effect)
			double.set_effect(effect, float(value))


func _animate_move() -> void:
	match move:
		Move.SPLIT:
			show_frame("walk", _walk_phase)
		Move.NOTES:
			var beat := _more.note_every / _haste()
			var part := fmod(move_time + beat * 0.5, beat) / beat
			show_frame("sweep" if _step == Step.WALK else "idle", part)
		Move.UMBRELLA:
			var part := 1.0
			if _count == 1 and not _hazards.is_empty():
				part = clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0) * 0.5
			show_frame("sweep", part)
		_:
			super._animate_move()
