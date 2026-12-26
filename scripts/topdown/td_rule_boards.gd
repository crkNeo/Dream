class_name TdRuleBoards
extends TdRule
## Lena 夢的規則：腳下的板子會掉。掉下去不會死，會回到幾秒前站的地方，重新往上爬。

const REACH := 42.0
const CREAK := 1.3
const GONE := 4.5
const HARM := 8.0
const BACK := 4.0
const VOID := Color(0.012, 0.016, 0.04)
const RIM := Color(0.42, 0.52, 0.72)
const PLANK := Color(0.5, 0.38, 0.27)


## 一塊會掉的地方。left 大於 0 是已經掉了，還有多久才回來。
class Hole:
	extends RefCounted
	var at := Vector2.ZERO
	var creak := CREAK
	var left := 0.0


var holes: Array[Hole] = []


func _come() -> void:
	var hole := Hole.new()
	hole.at = room.player.ground
	holes.append(hole)
	# 紅圈只是警告，傷害由掉下去的時候算。
	_mark(TdHazard.Shape.CIRCLE, hole.at, REACH, 0.0, CREAK).hits = false


func _tick(delta: float) -> void:
	var player := room.player
	for hole: Hole in holes.duplicate():
		if hole.creak > 0.0:
			hole.creak -= delta
			if hole.creak <= 0.0:
				hole.left = GONE
				room.effects.dust(hole.at, 18)
				Feel.shake(2.0)
			continue
		hole.left -= delta
		if hole.left <= 0.0:
			holes.erase(hole)
		elif player.ground.distance_to(hole.at) < REACH - 8.0 and not player.is_invulnerable():
			_fall()
			return


## 閃避跳得過去。
func _fall() -> void:
	var player := room.player
	var back := _safe_spot()
	var hit := HitInfo.new()
	hit.amount = HARM
	player.receive(hit, Vector2.ZERO)
	if not player.is_alive():
		return
	player.place(back)
	player.protect(0.8)
	room.lights.flash(back, Color(0.7, 0.85, 1.0), 120.0, 1.8, 0.3)
	room._pop(player, "又回到下面", Color(0.75, 0.88, 1.0), 13)


## 幾秒前站過、現在沒有破洞的地方。
func _safe_spot() -> Vector2:
	var player := room.player
	for beat: TdTape.Beat in player.tape.slice(BACK, BACK):
		var is_free := room.map.fits(beat.ground, 9.0)
		for hole: Hole in holes:
			is_free = is_free and beat.ground.distance_to(hole.at) > REACH + 6.0
		if is_free:
			return beat.ground
	# 一直站在原地：退到洞外面最近的地方。
	for far: int in [54, 76, 100, 130]:
		for turn: int in 12:
			var spot := player.ground + Vector2.from_angle(TAU * turn / 12.0) * far
			var is_out := holes.all(func(hole: Hole) -> bool:
				return spot.distance_to(hole.at) > REACH + 4.0)
			if is_out and room.map.fits(spot, 9.0):
				return spot
	# 四周都沒有地方站，就把洞補起來。
	holes.clear()
	return player.ground


func _draw() -> void:
	for hole: Hole in holes:
		var at := _spot(hole.at)
		if hole.left <= 0.0:
			var jolt := roundf(sin(_clock * 60.0) * 1.5)
			for index: int in 5:
				var y := (index - 2) * 8.0
				draw_line(at + Vector2(-30 + jolt, y), at + Vector2(30 + jolt, y - 3), PLANK, 1.0)
			continue
		# 快回來的時候洞會縮小。
		var part := clampf(hole.left * 2.0, 0.0, 1.0)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, REACH * 1.38 * part, RIM * Color(1, 1, 1, 0.55))
		draw_circle(Vector2(0, 5), REACH * 1.32 * part, VOID)
		draw_set_transform(Vector2.ZERO)
		for index: int in 4:
			var drop := fmod(GONE - hole.left + index * 0.2, 1.2)
			var fall := at + Vector2(-24 + index * 16, drop * 40.0)
			draw_line(fall, fall + Vector2(9, 3), Color(PLANK, clampf(1.0 - drop, 0.0, 1.0)), 2.0)
