class_name TdBossRoster
extends TdBoss
## Grace 的王「念名單的人」。站著不動念名單，地上的號碼照順序砸下來。
## 名單甩出去是一把鞭子；牠叫所有人轉頭的時候，要躲到桌子後面。

## 號碼排成蜂巢，圓和圓之間沒有空隙，要等念過的那格空出來。
const PAD_GAP := 99.0
const WHIP_WIDE := 0.5
const WHIP_HALF := 19.0
const RAYS := 96
const RAY_STEP := 8.0

var _room: TdRoom
var _more: RosterData


func furnish(room: TdRoom) -> void:
	_room = room
	_more = data as RosterData


func _all_moves() -> Array[Move]:
	return [Move.READ, Move.WHIP, Move.STARE]


func _rage_move() -> Move:
	return Move.PAIR


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.READ, Move.READ, Move.WHIP, Move.WHIP]
	if gap < _more.whip_reach * 0.6:
		bag.append(Move.WHIP)
	if _has_cover(_room.player.ground):
		bag.append_array([Move.STARE, Move.STARE])
	if is_enraged:
		bag.append_array([Move.PAIR, Move.PAIR])
	return bag


func _act(delta: float, player: TdPlayer) -> void:
	match move:
		Move.READ, Move.PAIR:
			_read(player)
		Move.WHIP:
			_whip(player)
		Move.STARE:
			_stare(player)
		_:
			super._act(delta, player)


func _face(player: TdPlayer) -> void:
	var offset := player.ground - ground
	if offset != Vector2.ZERO:
		aim = offset.normalized()


## 收招：預告都結束後，再停一下，這段是反擊的機會。
func _rest() -> void:
	if not _hazards.is_empty():
		move_time = 0.0
	elif move_time >= RECOVER_TIME:
		_begin(Move.STALK)


# ---- 念號碼 ----


func _read(player: TdPlayer) -> void:
	if _count > 0:
		_rest()
		return
	_count = 1
	_face(player)
	var pads: Array[Vector2] = [player.ground]
	var turn := _rng.randf() * TAU
	for index: int in 6:
		var spot := player.ground + Vector2.from_angle(turn + TAU * index / 6.0) * PAD_GAP
		if map.fits(spot, 8.0):
			pads.append(spot)
	# 自己洗牌，才會跟著同一個亂數走，檢查時每次都一樣。
	for index: int in range(pads.size() - 1, 0, -1):
		var other := _rng.randi() % (index + 1)
		var held := pads[index]
		pads[index] = pads[other]
		pads[other] = held
	for index: int in pads.size():
		var pad := _hazard(TdHazard.Shape.CIRCLE, pads[index], _more.read_reach, _more.read_damage)
		var turn_at := index
		var every := _more.read_every
		if move == Move.PAIR:
			turn_at = floori(index / 2.0)
			every = _more.pair_every
		pad.add_child(_number(turn_at + 1))
		pad.windup = (_more.read_windup + every * turn_at) / _haste()
		pad.knockback = 60.0


## 號碼畫在人的上面，主角站在正中間也看得到。
func _number(value: int) -> Label:
	var label := Label.new()
	label.text = str(value)
	label.label_settings = LabelSettings.new()
	label.label_settings.font_size = 24
	label.label_settings.outline_size = 6
	label.label_settings.font_color = Color(1.0, 0.95, 0.85)
	label.label_settings.outline_color = Color(0.2, 0.0, 0.04)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(40, 34)
	label.position = Vector2(-20, -17)
	label.z_index = 4
	return label


# ---- 名單鞭 ----


## 先甩三條，再補中間的兩條縫；半血後再甩一次三條。
func _whip(player: TdPlayer) -> void:
	if not _hazards.is_empty():
		move_time = 0.0
		return
	if _count >= (3 if is_enraged else 2):
		_rest()
		return
	if _count == 0:
		_face(player)
	var turns: Array[float] = [-WHIP_WIDE, 0.0, WHIP_WIDE]
	if _count == 1:
		turns = [-WHIP_WIDE * 0.5, WHIP_WIDE * 0.5]
	_count += 1
	for turn: float in turns:
		var way := aim.rotated(turn)
		var far := _ray(ground, way.angle(), _more.whip_reach)
		var lash := _hazard(TdHazard.Shape.LANE, ground, far, _more.whip_damage)
		lash.aim = way
		lash.half_width = WHIP_HALF
		lash.windup = _more.whip_windup / _haste()




# ---- 所有人轉頭 ----


## 看得到的地方全是紅的，桌子後面沒有。
func _stare(player: TdPlayer) -> void:
	if _count > 0:
		_rest()
		return
	_count = 1
	_face(player)
	var gaze := _hazard(TdHazard.Shape.SIGHT, ground, _more.stare_reach, _more.stare_damage)
	# 要跑一段路才躲得到，半血後也不變快。
	gaze.windup = _more.stare_windup
	gaze.knockback = 120.0
	gaze.outline = _view_from(ground)


func _view_from(at: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index: int in RAYS:
		var turn := TAU * index / RAYS
		points.append(Vector2.from_angle(turn) * _ray(at, turn, _more.stare_reach))
	return points


## 往這個方向看得到多遠。桌子和隔板都擋得住，地上的缺口擋不住。
func _ray(at: Vector2, turn: float, far: float) -> float:
	var way := Vector2.from_angle(turn)
	var length := 0.0
	while length < far:
		var kind := map.type_at(TdMap.cell_of(at + way * (length + RAY_STEP)))
		if kind == DreamLayout.LOW or kind == DreamLayout.BUILDING:
			break
		length += RAY_STEP
	return length


## 附近走得到的地方，有沒有躲得掉視線的位置。
func _has_cover(from: Vector2) -> bool:
	var view := _view_from(ground)
	for turn: int in 16:
		for gap: int in [60, 100, 140, 180, 220]:
			var spot := from + Vector2.from_angle(TAU * turn / 16.0) * gap
			if not map.fits(spot, 9.0) or not map.has_line(from, spot):
				continue
			if not Geometry2D.is_point_in_polygon(spot - ground, view):
				return true
	return false


# --- 畫面 -----------------------------------------------------------------


func _animate_move() -> void:
	match move:
		Move.WHIP:
			var part := 1.0
			if not _hazards.is_empty():
				part = clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0) * 0.5
			show_frame("sweep", part)
		Move.READ, Move.PAIR, Move.STARE:
			show_frame("idle", _clock)
		_:
			super._animate_move()
