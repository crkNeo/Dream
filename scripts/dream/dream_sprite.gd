class_name DreamSprite
extends Sprite2D
## 場景裡的一條物件圖。一個物件切成好幾條，擋住主角時整個一起變透明。

const FADED := 0.28

## 附近醒著的敵人，被擋住時也要看得見。由房間每個畫面更新。
static var threats: Array[Vector2] = []

var watch: TdPlayer
## 同一個物件的所有直條，由第一條負責判斷。
var group: Array[DreamSprite] = []
## 站在地面的哪裡，和它是什麼。只有第一條有。
var spot := Vector2.INF
var kind := ""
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


## 撞碎：每一條往外飛，落地就不見。
func smash(from: Vector2) -> void:
	set_process(false)
	var heading := (TdMap.to_screen(spot) - TdMap.to_screen(from)).normalized()
	for slice: DreamSprite in group:
		var far := heading * randf_range(20.0, 70.0) + Vector2(randf_range(-26.0, 26.0), 0)
		var fly := slice.create_tween().set_parallel()
		fly.tween_property(slice, "position", slice.position + far, 0.6)
		fly.tween_property(slice, "rotation", randf_range(-1.6, 1.6), 0.6)
		fly.tween_property(slice, "offset:y", slice.offset.y - randf_range(18.0, 46.0), 0.24)
		fly.tween_property(slice, "offset:y", slice.offset.y + 14.0, 0.34).set_delay(0.24)
		fly.tween_property(slice, "modulate:a", 0.0, 0.25).set_delay(0.35)
		fly.chain().tween_callback(slice.queue_free)


## 這一條有沒有蓋住站在 at 的人。
func covers(at: Vector2) -> bool:
	var left := position.x + offset.x - 6.0
	var right := position.x + offset.x + region_rect.size.x + 6.0
	var is_across := at.x > left and at.x < right
	return is_across and at.y < position.y - 2.0 and at.y > position.y + offset.y + 26.0
