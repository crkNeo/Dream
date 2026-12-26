class_name TdFlipbook
extends Sprite2D
## 一段連續圖的特效，播完自己消失。圖由 tools/make_flipbooks.py 產生，只有亮度，顏色是招式給的。

## 冰裂、光旋成一束再炸開、玻璃碎、光芒四射。
enum Kind { FROST, GATHER, GLASS, RAYS }

const SHEETS: Array[Texture2D] = [
	preload("res://art/fx/frost.png"), preload("res://art/fx/gather.png"),
	preload("res://art/fx/glass.png"), preload("res://art/fx/rays.png"),
]
const COLUMNS := 6
const ROWS := 4
const TILE := 96.0

static var _shared: ShaderMaterial

var full := 0.5

var _age := 0.0


## wide 是畫面上多寬。is_flat 的貼在地上，和衝擊波同一層，不會蓋住攻擊預告。
static func create(
	kind: Kind, wide: float, seconds: float, color: Color, is_flat := false
) -> TdFlipbook:
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = preload("res://shaders/dream_flipbook.gdshader")
	var book := TdFlipbook.new()
	book.texture = SHEETS[kind]
	book.hframes = COLUMNS
	book.vframes = ROWS
	book.full = seconds
	book.scale = Vector2(1.0, 0.5 if is_flat else 1.0) * wide / TILE
	book.flip_h = randf() < 0.5
	book.material = _shared
	book.z_index = -2 if is_flat else 0
	# 閃光和其他特效一樣，跟著「減少閃光」的設定變淡。
	book.modulate = Color(color, 1.0 if Feel.flash_enabled else 0.4)
	return book


func _process(delta: float) -> void:
	if Feel.is_frozen():
		return
	_age += delta
	if _age >= full:
		queue_free()
		return
	frame = mini(int(_age / full * COLUMNS * ROWS), COLUMNS * ROWS - 1)
