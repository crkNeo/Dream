class_name TdBossSong
extends TdBoss
## 第六晚以後的王共用：一招是一串拍子，時間到就放下一個預告，全部生效後停一下讓人反擊。
## 每隻王只要寫自己有哪些招、每一拍放什麼。

## 沒有破綻時，每一招放完停多久。
const REST := 0.62


## 一拍：幾秒之後做什麼。
class Beat:
	extends RefCounted
	var at := 0.0
	var play: Callable


	static func create(when: float, what: Callable) -> Beat:
		var beat := Beat.new()
		beat.at = when
		beat.play = what
		return beat


var _room: TdRoom
var _more: SongData
var _beats: Array[Beat] = []
## 最後一個預告生效的時間。
var _ended := 0.0


func make_boss(from_data: BossData) -> void:
	super.make_boss(from_data)
	_more = from_data as SongData
	radius = _more.wide
	tall = _more.high


func furnish(room: TdRoom) -> void:
	_room = room


## 自己的招：哪一招 → 排出這一招的拍子。
func _songs() -> Dictionary[Move, Callable]:
	return {}


## 每一招借哪個動作圖。
func _dances() -> Dictionary[Move, String]:
	return {}


func num(id: StringName) -> float:
	return _more.numbers[id]


func _begin(next: Move) -> void:
	super._begin(next)
	_beats.clear()
	_ended = 0.0
	var songs := _songs()
	if songs.has(next):
		_face(_room.player.ground)
		_beats.assign(songs[next].call(_room.player) as Array)


func _act(delta: float, player: TdPlayer) -> void:
	if not _songs().has(move):
		super._act(delta, player)
		return
	while not _beats.is_empty() and move_time >= _beats[0].at:
		(_beats.pop_front() as Beat).play.call()
	if not _beats.is_empty() or not _hazards.is_empty():
		_ended = move_time
	elif move_time >= _ended + REST / _haste():
		_begin(Move.STALK)


func _face(at: Vector2) -> void:
	if at.distance_to(ground) > 1.0:
		aim = (at - ground).normalized()


## 半血後拍子變快。預告本身不會短到來不及反應。
func _soon(seconds: float) -> float:
	return seconds / _haste()


# ---- 預告的寫法 ----


func _circle(id: String, at: Vector2) -> TdHazard:
	var mark := _hazard(TdHazard.Shape.CIRCLE, at, num(id + "_reach"), num(id + "_harm"))
	mark.windup = _soon(num(id + "_wait"))
	return mark


func _lane(id: String, from: Vector2, way: Vector2, half := 0.0) -> TdHazard:
	var mark := _hazard(TdHazard.Shape.LANE, from, num(id + "_reach"), num(id + "_harm"))
	mark.aim = way
	mark.half_width = half if half > 0.0 else num(id + "_half")
	mark.windup = _soon(num(id + "_wait"))
	return mark


## 一大片，只有洞裡安全。躲避要跑一段路，半血後也不變快。
func _field(id: String, at: Vector2, holes: Array[Vector3], reach := 0.0) -> TdHazard:
	var far := reach if reach > 0.0 else num(id + "_reach")
	var mark := _hazard(TdHazard.Shape.FIELD, at, far, num(id + "_harm"))
	mark.holes = holes
	mark.windup = num(id + "_wait")
	mark.knockback = 80.0
	return mark


# --- 畫面 -----------------------------------------------------------------


func _animate_move() -> void:
	var dance: String = _dances().get(move, "")
	if has_stopped or dance == "":
		super._animate_move()
		return
	var part := 1.0
	if not _hazards.is_empty():
		part = clampf(_hazards[0].age / _hazards[0].windup, 0.0, 1.0) * 0.6
	elif _beats.is_empty():
		part = 0.64 + clampf((move_time - _ended) / REST, 0.0, 1.0) * 0.36
	else:
		part = 0.1
	show_frame(dance, part)
