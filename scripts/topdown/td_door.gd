class_name TdDoor
extends DreamSprite
## 王的場地裡自己站著的門。敲門時會抖，打開時門後是光，或是一面牆。

var ground := Vector2.ZERO
var part := ""

var _atlas: DreamAtlas
var _knock_left := 0.0


static func create(at: Vector2, room: TdRoom) -> TdDoor:
	var door := TdDoor.new()
	door.ground = at
	door.position = TdMap.to_screen(at).round()
	door.centered = false
	door.region_enabled = true
	door.watch = room.player
	door.group = [door]
	door._atlas = room.theme.atlas
	if door._atlas != null:
		door.texture = door._atlas.albedo
		door.material = room.lights.sprite_material
	door.turn("shut")
	return door


## shut 關著、open 門後全是光、wall 門後是牆。
func turn(to: String) -> void:
	if part == to:
		return
	part = to
	if _atlas == null:
		return
	var slice: Array = _atlas.parts["king_" + to][0]
	region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
	offset = Vector2(slice[4], slice[5])


func knock(seconds: float) -> void:
	_knock_left = seconds


func _process(delta: float) -> void:
	super._process(delta)
	_knock_left = maxf(_knock_left - delta, 0.0)
	var shake := signf(sin(_knock_left * 70.0)) * 2.0 if _knock_left > 0.0 else 0.0
	position.x = roundf(TdMap.to_screen(ground).x) + shake
