class_name TdBossGround
extends TdBossSong
## Lena 的王「地面」。拱起來再落下，震出一圈一圈；裂縫往外開；最後整片往上撲，只有幾塊板子還在。

const RINGS_COUNT := 3
const BOARDS := 3


func _songs() -> Dictionary[Move, Callable]:
	return {Move.HEAVE: _heave, Move.CRACK: _crack, Move.RISE: _rise}


func _dances() -> Dictionary[Move, String]:
	return {Move.HEAVE: "stomp", Move.CRACK: "stomp", Move.RISE: "bar"}


func _all_moves() -> Array[Move]:
	return [Move.HEAVE, Move.CRACK, Move.SWEEP]


func _rage_move() -> Move:
	return Move.RISE


func _options(gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.HEAVE, Move.HEAVE, Move.CRACK, Move.CRACK]
	if gap < data.sweep_reach:
		bag.append_array([Move.SWEEP, Move.SWEEP])
	if is_enraged:
		bag.append_array([Move.RISE, Move.RISE])
	return bag


## 一圈一圈往外震：等前一圈過了，往裡面走。
func _heave(_player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	var wide := num(&"heave_wide")
	for index: int in RINGS_COUNT:
		beats.append(Beat.create(num(&"heave_every") * index, func() -> void:
			var holes: Array[Vector3] = []
			if index > 0:
				holes.append(Vector3(0, 0, wide * index))
			_field("heave", ground, holes, wide * (index + 1))))
	return beats


## 先裂幾條，再裂中間的縫。
func _crack(_player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	var count := int(num(&"crack_count"))
	for turn: int in 2:
		beats.append(Beat.create(_soon(num(&"crack_every")) * turn, func() -> void:
			for index: int in count:
				_lane("crack", ground, aim.rotated(TAU * (index + turn * 0.5) / count))))
	return beats


## 整片撲上來，附近幾塊板子還沒掉。
func _rise(player: TdPlayer) -> Array[Beat]:
	return [Beat.create(0.0, func() -> void:
		var holes: Array[Vector3] = []
		var turn := _rng.randf() * TAU
		for index: int in 16:
			if holes.size() >= BOARDS:
				break
			var far := 74.0 + 16.0 * (index % 4)
			var spot := player.ground + Vector2.from_angle(turn + index * 2.4) * far
			var is_free := map.fits(spot, 14.0) and map.has_line(player.ground, spot)
			for hole: Vector3 in holes:
				var gap := (spot - player.ground).distance_to(Vector2(hole.x, hole.y))
				is_free = is_free and gap > num(&"rise_hole") * 2.0
			if is_free:
				var at := spot - player.ground
				holes.append(Vector3(at.x, at.y, num(&"rise_hole")))
		if holes.is_empty():
			# 四周都站不下，就讓他原地不動也安全。
			holes.append(Vector3(0, 0, num(&"rise_hole")))
		_field("rise", player.ground, holes))]
