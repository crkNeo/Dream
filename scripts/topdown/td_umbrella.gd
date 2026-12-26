class_name TdUmbrella
extends DreamSprite
## 「認不得的人」撐著的黃傘，也是認出牠的辦法。由王每個畫面決定放在哪裡。

const FRAMES := 4

var _atlas: DreamAtlas
var _base := Vector2.ZERO


static func create(room: TdRoom) -> TdUmbrella:
	var umbrella := TdUmbrella.new()
	umbrella.centered = false
	umbrella.region_enabled = true
	umbrella._atlas = room.theme.atlas
	if umbrella._atlas != null:
		umbrella.texture = umbrella._atlas.albedo
		umbrella.material = room.lights.sprite_material
	return umbrella


## turn 是轉了幾格，height 是傘柄離地多高。
## holder 是拿傘的人在畫面上的位置：傘一定畫在他前面，背對著也看得到。
func show_at(at: Vector2, height: float, turn: float, holder := -INF) -> void:
	_cut("king_umbrella_%d" % posmod(int(turn), FRAMES))
	var spot := TdMap.to_screen(at).round()
	position = Vector2(spot.x, maxf(spot.y, holder + 1.0))
	offset = _base + Vector2(0, spot.y - position.y - roundf(height))


func lie_at(at: Vector2) -> void:
	_cut("king_umbrella_down")
	position = TdMap.to_screen(at).round()
	offset = _base


func _cut(part: String) -> void:
	if _atlas == null:
		return
	var slice: Array = _atlas.parts[part][0]
	region_rect = Rect2(slice[0], slice[1], slice[2], slice[3])
	_base = Vector2(slice[4], slice[5])
