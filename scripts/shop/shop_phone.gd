class_name ShopPhone
extends Sprite2D
## 櫃台上的老電話。每晚都在響，沒有人接。

signal rang

const RING := 1.5
const PAUSE := 3.4
const CELL := Vector2(48, 40)

## 沒有客人的時候小聲一點。
var is_quiet := false
var _clock := -2.0
var _is_ringing := false
var _bell := AudioStreamPlayer.new()


func _ready() -> void:
	centered = false
	region_enabled = true
	region_rect = Rect2(Vector2.ZERO, CELL)
	_bell.stream = load("res://art/sound/ring.wav") as AudioStream
	_bell.volume_db = -14.0
	add_child(_bell)


## 馬上響一次，對話裡會用到。
func ring_now() -> void:
	_clock = 0.0


func advance(delta: float) -> void:
	_clock += delta
	if _clock >= RING + PAUSE:
		_clock = 0.0
	var is_on := _clock >= 0.0 and _clock < RING
	if is_on and not _is_ringing:
		_bell.volume_db = -20.0 if is_quiet else -14.0
		_bell.play()
		rang.emit()
	_is_ringing = is_on
	var frame := 0
	if is_on:
		frame = 1 + int(_clock * 22.0) % 2
	region_rect = Rect2(Vector2(frame * CELL.x, 0), CELL)
	queue_redraw()


func is_ringing() -> bool:
	return _is_ringing


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	if not _is_ringing:
		return
	var center := offset + Vector2(24, 12)
	for index: int in 3:
		var part := fposmod(_clock * 1.6 + index / 3.0, 1.0)
		var tint := Color(1.0, 0.82, 0.5, 0.7 * (1.0 - part))
		draw_arc(center, 9.0 + part * 16.0, -PI * 0.86, -PI * 0.14, 14, tint, 1.0)
