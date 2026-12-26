class_name TdRuleHeadlights
extends TdRule
## 前任掌櫃夢的規則：遠處兩盞很小的燈，忽然就到了面前。紅線亮起來就離開那條路。

const WAIT := 1.5
const HALF := 24.0
const HARM := 16.0
const FAR := 420.0
## 開過去要多久。
const CROSS := 0.55
const BEAM := Color(1.0, 0.94, 0.78)

var _from := Vector2.ZERO
var _way := Vector2.RIGHT
var _length := 0.0
var _coming := -1.0
var _glows: Array[DreamGlow] = []


func _ready() -> void:
	for index: int in 2:
		var glow := DreamGlow.new()
		glow.material = DreamScenery.glow_material()
		glow.lift = 16.0
		glow.z_index = 4
		glow.visible = false
		add_child(glow)
		_glows.append(glow)


func _come() -> void:
	var at := room.player.ground
	var longest := 0.0
	for index: int in 8:
		var way := Vector2.from_angle(PI * 0.25 * index)
		var length := _clear(at, -way)
		if length > longest:
			longest = length
			_way = way
	_from = at - _way * longest
	_length = longest + _clear(at, _way)
	_coming = 0.0
	var lane := _mark(TdHazard.Shape.LANE, _from, _length, HARM, WAIT)
	lane.aim = _way
	lane.half_width = HALF
	lane.knockback = 260.0


func _clear(at: Vector2, way: Vector2) -> float:
	var length := 0.0
	while length < FAR and room.map.fits(at + way * (length + 12.0), 8.0):
		length += 12.0
	return length


## 前面一直是兩個小點，最後一下才放大。
func _tick(delta: float) -> void:
	if _coming >= 0.0:
		_coming += delta
	var is_over := _coming > WAIT + CROSS
	var part := clampf((_coming - WAIT + CROSS * 0.3) / CROSS, 0.0, 1.0)
	if is_over:
		_coming = -1.0
	var at := _from + _way * _length * part
	for index: int in 2:
		var glow := _glows[index]
		glow.visible = _coming >= 0.0
		if not glow.visible:
			continue
		var wide := lerpf(4.0, 15.0, smoothstep(0.0, 0.3, part))
		glow.position = _spot(at + _way.orthogonal() * wide * (1.0 if index == 0 else -1.0))
		glow.reach = lerpf(9.0, 60.0, smoothstep(0.0, 0.35, part))
		glow.color = BEAM * (0.7 + 0.5 * part) * (1.0 - smoothstep(0.8, 1.0, part))
		glow.queue_redraw()
	if part > 0.0 and part < 1.0:
		room.lights.flash(at + _way * 40.0, BEAM, 210.0, 2.2, 0.12)
