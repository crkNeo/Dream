class_name TdRuleFlowers
extends TdRule
## Mara 夢的規則：花一直長。站在花裡走得慢，揮打會把花打散，過一會兒又長回來。

const REACH := 56.0
const MOST := 16
const GROW := 2.4
const SLOW := 0.42
## 被打散之後剩幾成。
const CUT := 0.2
const AHEAD := 78.0
const TINTS: Array[Color] = [
	Color(0.68, 0.55, 0.93), Color(0.56, 0.42, 0.82), Color(0.86, 0.76, 1.0), Color(0.95, 0.9, 0.98),
]
const LEAF := Color(0.24, 0.4, 0.3)


## 一叢花：在哪裡、長到幾成、每一朵在哪。
class Patch:
	extends RefCounted
	var at := Vector2.ZERO
	var size := 0.0
	## 最多長到幾成，花苞留下的比較小片。
	var most := 1.0
	var blooms: Array[Vector3] = []


## 被打散的花瓣。
class Petal:
	extends RefCounted
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var left := 0.8
	var tint := Color.WHITE


var patches: Array[Patch] = []

var _petals: Array[Petal] = []


func _ready() -> void:
	room.player.swung.connect(_on_swung)


func _exit_tree() -> void:
	room.player.drag = 0.0


func _come() -> void:
	var player := room.player
	var way := player.move_direction if player.move_direction != Vector2.ZERO else player.aim
	var at := player.ground + way * AHEAD
	if not room.map.fits(at, 10.0):
		at = player.ground
	plant(at)


## 在這裡長出一叢。花苞倒下時也會叫。
func plant(at: Vector2, most := 1.0) -> void:
	var patch := Patch.new()
	patch.at = at
	patch.most = most
	for index: int in 40:
		var far := sqrt((index + 0.5) / 40.0) * REACH
		var spot := Vector2.from_angle(index * 2.4) * far
		if room.map.fits(at + spot, 3.0):
			patch.blooms.append(Vector3(spot.x, spot.y, randf_range(5.0, 12.0)))
	patches.append(patch)
	if patches.size() > MOST:
		patches.pop_front()


func _tick(delta: float) -> void:
	var is_inside := false
	for patch: Patch in patches:
		patch.size = minf(patch.size + delta / GROW, patch.most)
		is_inside = is_inside or room.player.ground.distance_to(patch.at) < REACH * patch.size
	room.player.drag = SLOW if is_inside else 0.0
	for petal: Petal in _petals.duplicate():
		petal.left -= delta
		petal.speed.y += 90.0 * delta
		petal.at += petal.speed * delta
		if petal.left <= 0.0:
			_petals.erase(petal)


func _on_swung(_step: int) -> void:
	var player := room.player
	for patch: Patch in patches:
		var gap := patch.at - player.ground
		if gap.length() > REACH * patch.size + 46.0 or patch.size < 0.3:
			continue
		if gap.length() > 30.0 and gap.normalized().dot(player.aim) < 0.1:
			continue
		patch.size = CUT
		for index: int in 14:
			var petal := Petal.new()
			petal.at = _spot(patch.at + Vector2.from_angle(randf() * TAU) * randf() * REACH * 0.7)
			petal.speed = Vector2(randf_range(-70, 70), randf_range(-90, -20))
			petal.left = randf_range(0.5, 1.0)
			petal.tint = TINTS[index % TINTS.size()]
			_petals.append(petal)


func _draw() -> void:
	for patch: Patch in patches:
		var foot := _spot(patch.at)
		for index: int in patch.blooms.size():
			var bloom := patch.blooms[index]
			var far := Vector2(bloom.x, bloom.y).length() / REACH
			var tall := bloom.z * clampf((patch.size - far) * 3.0 + 0.2, 0.0, 1.0)
			if tall < 1.5:
				continue
			var at := (foot + TdMap.to_screen(Vector2(bloom.x, bloom.y))).round()
			var top := at + Vector2(roundf(sin(_clock * 1.6 + index) * 1.2), -roundf(tall))
			draw_line(at, top, LEAF, 1.0)
			var tint := TINTS[index % TINTS.size()]
			draw_rect(Rect2(top - Vector2(2, 2), Vector2(4, 3)), tint)
			draw_rect(Rect2(top - Vector2(1, 3), Vector2(2, 1)), tint.lightened(0.3))
	for petal: Petal in _petals:
		draw_rect(Rect2(petal.at.round(), Vector2(3, 2)), Color(petal.tint, minf(petal.left * 2.0, 1.0)))
