class_name TdBossCall
extends TdBossSong
## 哥哥的王「響個不停的電話」，擋在門口。響七聲，每一聲都落在你站的地方；
## 半血後會響第八聲，整個屋子都是，只有牠面前安全。

const RINGS_LEFT := 7

## 正在響第幾聲，畫在牠頭上。
var count := 0


func _songs() -> Dictionary[Move, Callable]:
	return {Move.RINGS: _rings, Move.CORD: _cord, Move.EIGHTH: _eighth}


func _dances() -> Dictionary[Move, String]:
	return {Move.RINGS: "bar", Move.CORD: "sweep", Move.EIGHTH: "bar"}


func _all_moves() -> Array[Move]:
	return [Move.RINGS, Move.CORD, Move.STOMP]


func _rage_move() -> Move:
	return Move.EIGHTH


func _options(_gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.RINGS, Move.CORD, Move.CORD, Move.STOMP, Move.STOMP]
	if is_enraged:
		bag.append_array([Move.EIGHTH, Move.EIGHTH])
	return bag


func _rings(player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	for index: int in RINGS_LEFT:
		beats.append(Beat.create(_soon(num(&"rings_every")) * index, func() -> void:
			count = index + 1
			_face(player.ground)
			_circle("rings", player.ground)))
	return beats


## 話筒拉著捲線甩一圈，順著同一個方向走就追不上。
func _cord(_player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	for index: int in int(num(&"cord_count")):
		var turn := side * (index * num(&"cord_turn") - 0.7)
		beats.append(Beat.create(_soon(num(&"cord_every")) * index, func() -> void:
			_lane("cord", ground, aim.rotated(turn))))
	return beats


func _eighth(_player: TdPlayer) -> Array[Beat]:
	return [Beat.create(0.0, func() -> void:
		count = RINGS_LEFT + 1
		var at := aim * num(&"eighth_gap")
		_field("eighth", ground, [Vector3(at.x, at.y, num(&"eighth_hole"))]))]


func _begin(next: Move) -> void:
	count = 0
	super._begin(next)
