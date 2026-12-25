class_name TdParcel
extends DreamSprite
## 「來退貨的人」丟的退貨箱。落地後擋路，也擋得住牠衝過來。

const START_HEIGHT := 70.0

var from := Vector2.ZERO
## 落地之後佔住的格子。
var cell := Vector2i.ZERO
var is_down := false

var _hazard: TdHazard
var _base := Vector2.ZERO


static func create(at: Vector2, hazard: TdHazard, room: TdRoom) -> TdParcel:
	var box := TdParcel.new()
	box.from = at
	box._hazard = hazard
	box.centered = false
	box.region_enabled = true
	box.watch = room.player
	box.group = [box]
	var atlas := room.theme.atlas
	if atlas != null:
		var slice: Array = atlas.parts["king_box"][0]
		box.texture = atlas.albedo
		box.material = room.lights.sprite_material
		box.region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
		box._base = Vector2(slice[4], slice[5])
	box._fly()
	return box


func settle(on: Vector2i) -> void:
	is_down = true
	cell = on
	position = TdMap.to_screen(TdMap.cell_center(on)).round()
	offset = _base


func _process(delta: float) -> void:
	if is_down:
		super._process(delta)
	elif is_instance_valid(_hazard):
		_fly()
	else:
		# 王被打斷，預告收掉了，箱子也不會落地。
		queue_free()


func _fly() -> void:
	var part := clampf(_hazard.age / _hazard.windup, 0.0, 1.0)
	position = TdMap.to_screen(from.lerp(_hazard.ground, part)).round()
	offset = _base - Vector2(0, roundf(START_HEIGHT * (1.0 - part) + sin(part * PI) * 70.0))
