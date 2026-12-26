class_name TdBossMishap
extends TdBossSong
## Oscar 的王「已經發生的事」：一台站起來的搖獎機。球照號碼一顆一顆落下，整台會倒下來砸人。
## 半血後，剛才落過球的地方會一起再落一次：牆上早就寫好了。

const BALLS := 6
const KEEP := 12

## 最近落過球的地方。
var _drawn: Array[Vector2] = []


func _songs() -> Dictionary[Move, Callable]:
	return {Move.DRAW: _draw_balls, Move.TOPPLE: _topple, Move.SAME: _same}


func _dances() -> Dictionary[Move, String]:
	return {Move.DRAW: "bar", Move.TOPPLE: "stomp", Move.SAME: "bar"}


func _all_moves() -> Array[Move]:
	return [Move.DRAW, Move.TOPPLE, Move.SWEEP]


func _rage_move() -> Move:
	return Move.SAME


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.DRAW, Move.DRAW, Move.TOPPLE, Move.TOPPLE]
	if gap < data.sweep_reach:
		bag.append_array([Move.SWEEP, Move.SWEEP, Move.SWEEP])
	if is_enraged and not _drawn.is_empty():
		bag.append_array([Move.SAME, Move.SAME])
	return bag


## 一排球從牠那邊滾過來，第二排補在旁邊。
func _draw_balls(player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	for row: int in 2:
		beats.append(Beat.create(_soon(num(&"draw_every")) * row, func() -> void:
			_face(player.ground)
			var side := aim.orthogonal() * num(&"draw_step") * (0.0 if row == 0 else _pick_side())
			for index: int in BALLS:
				_drop_ball(ground + side + aim * num(&"draw_step") * (index + 1), index)))
	return beats


func _pick_side() -> float:
	return -1.0 if _rng.randf() < 0.5 else 1.0


func _drop_ball(at: Vector2, index: int) -> void:
	if not map.fits(at, 8.0):
		return
	var ball := _circle("draw", at)
	ball.windup += num(&"draw_gap") * index
	_drawn.append(at)
	if _drawn.size() > KEEP:
		_drawn.pop_front()


## 整台往前倒，砸在地上，再往反方向歪回去。
func _topple(player: TdPlayer) -> Array[Beat]:
	var fall := func() -> void: _lane("topple", ground, aim)
	var back := func() -> void:
		_face(player.ground)
		_lane("topple", ground, aim)
	return [Beat.create(0.0, fall), Beat.create(_soon(num(&"topple_every")), back)]


func _same(player: TdPlayer) -> Array[Beat]:
	return [Beat.create(0.0, func() -> void:
		for at: Vector2 in _drawn:
			_circle("same", at)
		if _drawn.all(func(at: Vector2) -> bool: return at.distance_to(player.ground) > 40.0):
			_circle("same", player.ground))]
