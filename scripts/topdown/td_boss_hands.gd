class_name TdBossHands
extends TdBossSong
## Mara 的王「還記得怎麼包花的手」。牠不擋你，是擋她。
## 兩手一合是一條橫線，剪刀從兩邊剪過來，緞帶圈起來時只有花的旁邊安全。

const SNIP_WIDE := 0.42


func _songs() -> Dictionary[Move, Callable]:
	return {
		Move.CLAP: _clap, Move.SNIP: _snip, Move.RIBBON: _ribbon, Move.PETALS: _petals,
	}


func _dances() -> Dictionary[Move, String]:
	return {
		Move.CLAP: "stomp", Move.SNIP: "sweep", Move.RIBBON: "bar", Move.PETALS: "bar",
	}


func _all_moves() -> Array[Move]:
	return [Move.CLAP, Move.SNIP, Move.RIBBON]


func _rage_move() -> Move:
	return Move.PETALS


func _options(_gap: float) -> Array[Move]:
	var bag: Array[Move] = [Move.CLAP, Move.CLAP, Move.SNIP, Move.SNIP, Move.RIBBON]
	if is_enraged:
		bag.append_array([Move.PETALS, Move.PETALS])
	return bag


## 從兩邊往中間合起來：先橫的，再直的。
func _clap(player: TdPlayer) -> Array[Beat]:
	var beats: Array[Beat] = []
	for index: int in 3 if is_enraged else 2:
		beats.append(Beat.create(_soon(num(&"clap_every")) * index, func() -> void:
			_face(player.ground)
			var way := aim.orthogonal() if index % 2 == 0 else aim
			_lane("clap", player.ground - way * num(&"clap_reach") * 0.5, way)))
	return beats


## 兩片刀從兩側剪進來，最後剪在正中間。
func _snip(_player: TdPlayer) -> Array[Beat]:
	var sides := func() -> void:
		for turn: float in [-SNIP_WIDE, SNIP_WIDE]:
			_lane("snip", ground, aim.rotated(turn))
	var middle := func() -> void: _lane("snip", ground, aim)
	return [Beat.create(0.0, sides), Beat.create(_soon(num(&"snip_every")), middle)]


## 緞帶繞一圈纏過來，要鑽到手的旁邊。
func _ribbon(_player: TdPlayer) -> Array[Beat]:
	return [Beat.create(0.0, _wrap)]


func _wrap() -> void:
	_field("ribbon", ground, [Vector3(0, 0, num(&"ribbon_hole"))])


## 半血後：先靠近、再離開、再靠近。
func _petals(_player: TdPlayer) -> Array[Beat]:
	var every := num(&"petals_every")
	var bloom := func() -> void: _circle("petals", ground)
	return [Beat.create(0.0, _wrap), Beat.create(every, bloom), Beat.create(every * 2.0, _wrap)]
