class_name ShopPortal
extends Sprite2D
## 客人睡著之後，在他身邊撕開的傳送門。

const SIZE := Vector2(64, 96)

var _paint := ShaderMaterial.new()
var _open := 0.0
var _target := 0.0


func _ready() -> void:
	var blank := Image.create(int(SIZE.x), int(SIZE.y), false, Image.FORMAT_RGBA8)
	blank.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(blank)
	centered = false
	offset = Vector2(-SIZE.x * 0.5, -SIZE.y + 7.0)
	_paint.shader = load("res://shaders/portal.gdshader") as Shader
	material = _paint
	_apply()


func tear_open() -> void:
	_target = 1.0
	if ShopView.is_instant:
		_open = 1.0
		_apply()


func shut() -> void:
	_target = 0.0
	_open = 0.0
	_apply()


func is_open() -> bool:
	return _target > 0.0


func _process(delta: float) -> void:
	if _open != _target:
		_open = move_toward(_open, _target, delta * 1.3)
		_apply()


func _apply() -> void:
	# 撕開時會稍微衝過頭再彈回來。
	var part := _open
	var swell := sin(part * PI) * 0.22
	_paint.set_shader_parameter("open", clampf(part * part * (3.0 - 2.0 * part) + swell, 0.0, 1.0))
	visible = _open > 0.0
