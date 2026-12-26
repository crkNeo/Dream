class_name TdBus
extends DreamSprite
## 「昨天的自己」叫來的公車。沿著紅線開過去，紅線生效的那一刻剛好開到正中間。

## 從線的一頭開到另一頭要多久。
const CROSS := 0.7
const LIGHT := Color(1.0, 0.9, 0.62)

var _room: TdRoom
var _lane: TdHazard
var _from := Vector2.ZERO
var _way := Vector2.RIGHT
var _length := 0.0
var _left := 0.0
var _dusted := 0.0


static func create(room: TdRoom, lane: TdHazard, is_along_y: bool) -> TdBus:
	var bus := TdBus.new()
	bus._room = room
	bus._lane = lane
	bus._from = lane.ground
	bus._way = lane.aim
	bus._length = lane.reach
	bus._left = lane.windup
	bus.centered = false
	bus.region_enabled = true
	bus.visible = false
	if room.theme.atlas != null:
		var slice: Array = room.theme.atlas.parts["king_bus_%d" % int(is_along_y)][0]
		bus.texture = room.theme.atlas.albedo
		bus.material = room.lights.sprite_material
		bus.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
		bus.offset = Vector2(slice[4], slice[5])
	return bus


func _physics_process(delta: float) -> void:
	if not Feel.is_frozen():
		advance(delta)


func advance(delta: float) -> void:
	# 王被打斷，紅線收掉的話，還沒開進來的車也不來了。
	if not visible and not is_instance_valid(_lane):
		queue_free()
		return
	_left -= delta
	var part := 0.5 - _left / CROSS
	visible = part > 0.0
	if part >= 1.0:
		queue_free()
		return
	var at := _from + _way * _length * clampf(part, 0.0, 1.0)
	position = TdMap.to_screen(at).round()
	# 開進來和開出去的時候慢慢出現、慢慢不見，場地外面是空的。
	self_modulate.a = clampf(minf(part, 1.0 - part) * 7.0, 0.0, 1.0)
	_dusted += delta
	if visible and _dusted >= 0.05:
		_dusted = 0.0
		_room.effects.dust(at - _way * 60.0, 5)
		_room.lights.flash(at + _way * 90.0, LIGHT, 190.0, 1.6, 0.12)
