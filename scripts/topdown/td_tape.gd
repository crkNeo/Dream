class_name TdTape
extends RefCounted
## 主角剛剛做過什麼：走過哪裡、什麼姿勢、有沒有出手。「昨天的自己」照著重做，沒剪過的車票靠它回到幾秒前。
## 每打倒一隻王會留一份進存檔，第九晚用。

## 一秒記幾格。
const RATE := 15.0
## 最多記幾秒。
const LONGEST := 20.0


class Beat:
	extends RefCounted
	var ground := Vector2.ZERO
	var aim := Vector2.RIGHT
	var action := "idle"
	var frame := 0
	var health := 1.0
	## 這一格剛揮出去或放出一招。
	var has_struck := false


var beats: Array[Beat] = []

var _wait := 0.0
var _has_struck := false


func clear() -> void:
	beats.clear()
	_wait = 0.0
	_has_struck = false


func strike() -> void:
	_has_struck = true


func record(from: TdActor, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait += 1.0 / RATE
	var beat := Beat.new()
	beat.ground = from.ground
	beat.aim = from.aim
	beat.action = from.action
	beat.frame = from.frame
	beat.health = from.health
	beat.has_struck = _has_struck
	_has_struck = false
	beats.append(beat)
	if beats.size() > int(RATE * LONGEST):
		beats.pop_front()


## 從 back 秒前開始的 span 秒。紀錄不夠長就有多少給多少。
func slice(back: float, span: float) -> Array[Beat]:
	var from := maxi(beats.size() - int(back * RATE), 0)
	return beats.slice(from, from + int(span * RATE))


## seconds 秒前的那一格。沒有紀錄就是空的。
func ago(seconds: float) -> Beat:
	if beats.is_empty():
		return null
	return beats[maxi(beats.size() - 1 - int(seconds * RATE), 0)]


## 從 seconds 秒前往現在找，第一個現在還站得下的地方。那裡可能已經被王丟的箱子佔住。
func free_spot(seconds: float, map: TdMap, otherwise: Vector2) -> Vector2:
	for beat: Beat in slice(seconds, seconds):
		if map.fits(beat.ground, 9.0):
			return beat.ground
	return otherwise


## 存檔用：每格一行，位置從場地中間算。場地翻過面的先翻回來，重播的那一張沒有翻。
func pack(center: Vector2, is_flipped := false) -> Array:
	return beats.map(func(beat: Beat) -> String:
		var at := beat.ground - center
		var aim := beat.aim
		if is_flipped:
			at = Vector2(at.y, at.x)
			aim = Vector2(aim.y, aim.x)
		return "%d,%d,%d,%s,%d,%d" % [
			at.x, at.y, FigureSheet.direction_of(aim), beat.action, beat.frame,
			int(beat.has_struck)
		])


## 存檔讀回來的。看不懂的那幾格跳過，不能因為一格壞掉就整段沒有。
static func unpack(rows: Array, center: Vector2) -> Array[Beat]:
	var found: Array[Beat] = []
	for row: Variant in rows:
		var part := str(row).split(",")
		if part.size() < 6:
			continue
		var beat := Beat.new()
		beat.ground = center + Vector2(part[0].to_float(), part[1].to_float())
		beat.aim = FigureSheet.aim_of(part[2].to_int())
		beat.action = part[3]
		beat.frame = maxi(part[4].to_int(), 0)
		beat.has_struck = part[5] == "1"
		found.append(beat)
	return found
