class_name DreamSprite
extends Sprite2D
## 場景裡的一條物件圖。一個物件切成好幾條，擋住主角時整個一起變透明。

const FADED := 0.28

## 附近醒著的敵人，被擋住時也要看得見。由房間每個畫面更新。
static var threats: Array[Vector2] = []

var watch: TdPlayer
## 同一個物件的所有直條，由第一條負責判斷。
var group: Array[DreamSprite] = []
## 漂在空中，慢慢上下浮動。
var floats := false

var _clock := randf() * 6.0
var _shift := 0.0


func _ready() -> void:
	set_process(floats or (watch != null and not group.is_empty()))


func _process(delta: float) -> void:
	if floats:
		_clock += delta
		offset.y += roundf(sin(_clock * 0.8) * 3.0) - _shift
		_shift = roundf(sin(_clock * 0.8) * 3.0)
		return
	var hides := false
	for slice: DreamSprite in group:
		hides = hides or slice.covers(watch.position)
		for at: Vector2 in threats:
			hides = hides or slice.covers(at)
	var next := move_toward(modulate.a, FADED if hides else 1.0, delta * 5.0)
	for slice: DreamSprite in group:
		slice.modulate.a = next


## 這一條有沒有蓋住站在 at 的人。
func covers(at: Vector2) -> bool:
	var left := position.x + offset.x - 6.0
	var right := position.x + offset.x + region_rect.size.x + 6.0
	var is_across := at.x > left and at.x < right
	return is_across and at.y < position.y - 2.0 and at.y > position.y + offset.y + 26.0
