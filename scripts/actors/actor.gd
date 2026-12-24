class_name Actor
extends Node2D
## 主角與敵人的共同部分。原點在腳底，全部站在同一條地面上。

signal damaged(hit: HitInfo)
signal defeated

const FLASH_TIME := 0.08
const KNOCKBACK_STOP := 900.0

@export var max_health := 100.0
@export var body_size := Vector2(24, 48)

var health := 100.0
var facing := 1.0
var min_x := -INF
var max_x := INF

var _knockback := 0.0
var _flash_left := 0.0


func hurtbox() -> Rect2:
	return Rect2(position.x - body_size.x * 0.5, position.y - body_size.y, body_size.x, body_size.y)


## 從身體中心往前延伸的攻擊範圍。
func front_box(reach: float, height: float) -> Rect2:
	var left := position.x if facing > 0.0 else position.x - reach
	return Rect2(left, position.y - height, reach, height)


func is_alive() -> bool:
	return health > 0.0


func take_hit(hit: HitInfo) -> bool:
	if not is_alive():
		return false
	health = maxf(health - hit.amount, 0.0)
	_flash_left = FLASH_TIME
	_knockback = hit.direction * hit.knockback
	damaged.emit(hit)
	if not is_alive():
		defeated.emit()
	return true


func _tick_body(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	if _knockback != 0.0:
		_shift(_knockback * delta)
		_knockback = move_toward(_knockback, 0.0, KNOCKBACK_STOP * delta)


func _shift(distance: float) -> void:
	position.x = clampf(position.x + distance, min_x, max_x)


func _tint(color: Color) -> Color:
	return Color.WHITE if _flash_left > 0.0 else color
